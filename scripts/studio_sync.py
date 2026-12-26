"""Integrator-only: trigger Edit-mode rebuilds (and optional script push when Rojo is offline).

Rojo (port 34872) syncs src/{shared,server,client} live into the open Studio, so by default
this script does NOT push script sources — it waits briefly for Rojo, invalidates ModuleScript
require caches, and executes the smallest safe rebuild. Pass --push only if Rojo is disconnected.

Usage:
  py -3 scripts/studio_sync.py --build --build-mode auto
  py -3 scripts/studio_sync.py --build --build-mode full
  py -3 scripts/studio_sync.py --push --changed --prune --build
"""
import argparse
import hashlib
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mcp_driver import C

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
MANIFEST = os.path.join(ROOT, "data", "tmp", "sync_manifest.json")

ROOT_SPECS = [
    ("shared", "game.ReplicatedStorage", "Shared", "Folder"),
    ("server", "game.ServerScriptService", "Server", "Script"),
    ("client", "game.StarterPlayer.StarterPlayerScripts", "Client", "LocalScript"),
]


def long_str(s: str) -> str:
    eq = "===="
    while ("]" + eq + "]") in s:
        eq += "="
    return "[" + eq + "[\n" + s + "]" + eq + "]"


def all_modules() -> list[str]:
    """Return all .luau/.lua files under src/{shared,server,client} as src/... posix paths."""
    out: list[str] = []
    for sub, _, _, _ in ROOT_SPECS:
        base = os.path.join(SRC, sub)
        if not os.path.isdir(base):
            continue
        for dp, dn, fn in os.walk(base):
            dn.sort()
            for f in sorted(fn):
                if f.endswith(".luau") or f.endswith(".lua"):
                    rel = os.path.relpath(os.path.join(dp, f), ROOT).replace(os.sep, "/")
                    out.append(rel)
    return out


def normalize_rel(f: str) -> str:
    f = f.strip().replace("\\", "/")
    if f.startswith("src/"):
        return f
    return "src/shared/" + f.lstrip("/")


def sha1_file(rel: str) -> str:
    with open(os.path.join(ROOT, rel), "rb") as fp:
        return hashlib.sha1(fp.read()).hexdigest()


def studio_target(rel: str) -> tuple[str, list[str], str]:
    """Map src/{shared,server,client}/... to (root_expr, path_segments, class_name)."""
    parts = rel.split("/")
    if len(parts) < 3 or parts[0] != "src":
        raise ValueError(f"Unsupported path: {rel}")
    sub = parts[1]
    inner = parts[2:]
    stem_last = inner[-1].rsplit(".", 1)[0]
    inner[-1] = stem_last

    root_expr = "game.ReplicatedStorage"
    root_name = "Shared"
    root_class = "Folder"
    for s, expr, rname, rcls in ROOT_SPECS:
        if s == sub:
            root_expr, root_name, root_class = expr, rname, rcls
            break
    else:
        raise ValueError(f"Unsupported src root: {sub}")

    cls = "ModuleScript"
    if len(inner) == 1 and inner[0] == "init.server":
        return root_expr, [root_name], "Script"
    if len(inner) == 1 and inner[0] == "init.client":
        return root_expr, [root_name], "LocalScript"
    if len(inner) == 1 and inner[0] == "init":
        return root_expr, [root_name], "ModuleScript"

    if inner[-1] in ("init", "init.server", "init.client") and len(inner) > 1:
        if inner[-1] == "init.server":
            cls = "Script"
        elif inner[-1] == "init.client":
            cls = "LocalScript"
        inner = inner[:-1]
    elif inner[-1].endswith(".server"):
        inner[-1] = inner[-1][: -len(".server")]
        cls = "Script"
    elif inner[-1].endswith(".client"):
        inner[-1] = inner[-1][: -len(".client")]
        cls = "LocalScript"

    return root_expr, [root_name] + inner, cls


def infer_build_mode(changed_files: list[str]) -> str:
    """Pick the smallest safe Edit-mode rebuild scope for the given changed file paths."""
    luau_files = [
        normalize_rel(f)
        for f in changed_files
        if f.endswith(".luau") or f.endswith(".lua")
    ]
    if not luau_files:
        return "none"

    if all(
        f.startswith("src/shared/Lighting/") or f == "src/shared/DayCycle.luau"
        for f in luau_files
    ):
        return "lighting"

    runtime_only_prefixes = (
        "src/client/",
        "src/server/",
        "src/shared/Audio/",
        "src/shared/People/",
        "src/shared/Ui/",
        "src/shared/Locomotion/",
        "src/shared/Economy/",
        "src/shared/Interaction/",
    )
    runtime_only_exact = {
        "src/shared/Traffic.luau",
        "src/shared/NightLights.luau",
        "src/shared/Nature/SeasonVFX.luau",
    }
    if all(
        f.startswith(runtime_only_prefixes) or f in runtime_only_exact
        for f in luau_files
    ):
        return "none"

    barrier_only = {
        "src/shared/Build/Kits/PerimeterBarrier.luau",
        "src/shared/Build/Kits/BackdropHills.luau",
    }
    if all(f in barrier_only for f in luau_files):
        return "barrier"

    if all(f.startswith("src/shared/Build/Streetscape/") for f in luau_files):
        return "streetscape"

    return "full"


ENSURE_HEADER = """
local HttpService = game:GetService("HttpService")
local SES = game:GetService("ScriptEditorService")
local function ensure(root, path, targetClass)
  local cur = root
  for i = 1, #path - 1 do
    local n = cur:FindFirstChild(path[i])
    if not n then
      n = Instance.new("Folder")
      n.Name = path[i]
      n.Parent = cur
    end
    cur = n
  end
  local name = path[#path]
  local inst = cur:FindFirstChild(name)
  if inst and inst.ClassName ~= targetClass then
    local newInst = Instance.new(targetClass)
    newInst.Name = name
    for _, ch in ipairs(inst:GetChildren()) do
      ch.Parent = newInst
    end
    newInst.Parent = cur
    inst:Destroy()
    inst = newInst
  elseif not inst then
    inst = Instance.new(targetClass)
    inst.Name = name
    inst.Parent = cur
  end
  return inst
end
local function setsrc(ms, s)
  if #s < 199000 then
    ms.Source = s
  else
    SES:UpdateSourceAsync(ms, function() return s end)
  end
end
local n = 0
local fails = {}
"""

COLLECT_METRICS_LUAU = r"""
local HttpService = game:GetService("HttpService")
local function collectDistrictMetrics(modeName, buildSec)
  local f = workspace:FindFirstChild("District")
  if not f then
    return HttpService:JSONEncode({ error = "NO_DISTRICT", buildMode = modeName, buildSeconds = buildSec })
  end
  local parts, meshes, desc = 0, 0, 0
  local breakdown = {
    buildings = 0,
    streetscape = 0,
    streets = 0,
    roadNetwork = 0,
    cadastral = 0,
    barrier = 0,
    backdrop = 0,
    playgrounds = 0,
    streetFurniture = 0,
    other = 0,
  }
  local streetNames = {
    SchoolEast = true, SchoolNorth = true, SchoolSouth = true, SchoolWest = true,
    Gangnam6Gil = true, Gangnam6GilEast = true, Gangnam7Gil = true, SouthLane = true,
    JeonghaRoad63 = true, JeonghaConnectorS1 = true, JeonghaConnectorS2 = true,
    JeonghaConnectorS3 = true, ConnectorWest = true, SouthwestLink = true,
  }
  for _, c in ipairs(f:GetChildren()) do
    local cParts = 0
    if c:IsA("BasePart") then
      cParts += 1
      parts += 1
      if c:IsA("MeshPart") then meshes += 1 end
    end
    desc += 1
    for _, d in ipairs(c:GetDescendants()) do
      desc += 1
      if d:IsA("BasePart") then
        cParts += 1
        parts += 1
        if d:IsA("MeshPart") then meshes += 1 end
      end
    end
    if c:GetAttribute("blockId") then
      breakdown.buildings += cParts
    elseif c.Name == "Streetscape" then
      breakdown.streetscape += cParts
    elseif c.Name == "RoadNetwork" then
      breakdown.roadNetwork += cParts
    elseif c.Name == "CadastralGround" then
      breakdown.cadastral += cParts
    elseif c.Name == "PerimeterBarrier" then
      breakdown.barrier += cParts
    elseif c.Name == "BackdropHills" then
      breakdown.backdrop += cParts
    elseif c.Name == "Playgrounds" then
      breakdown.playgrounds += cParts
    elseif streetNames[c.Name] then
      breakdown.streets += cParts
    elseif string.find(c.Name, "^StreetFurniture_") then
      breakdown.streetFurniture += cParts
    else
      breakdown.other += cParts
    end
  end
  local attrs = f:GetAttributes()
  attrs.buildMode = modeName
  attrs.baseParts = parts
  attrs.meshParts = meshes
  attrs.descendants = desc
  attrs.buildSeconds = math.floor(buildSec * 100) / 100
  attrs.partBreakdown = breakdown
  return HttpService:JSONEncode(attrs)
end
"""

SHADOW_RUN_PREFIX = r"""
local __RS = game:GetService("ReplicatedStorage")
local __origShared = __RS:FindFirstChild("Shared")
if not __origShared then return "BUILD_FAILED: ReplicatedStorage.Shared missing" end
local __runShared = __origShared:Clone()
__origShared.Name = "__SharedRojoLive"
__runShared.Name = "Shared"
__runShared.Parent = __RS
local __okShadow, __shadowRes = pcall(function()
"""

SHADOW_RUN_SUFFIX = r"""
end)
if __runShared and __runShared.Parent then __runShared:Destroy() end
if __origShared and __origShared.Parent then __origShared.Name = "Shared" end
if not __okShadow then return "BUILD_FAILED: " .. tostring(__shadowRes) end
return __shadowRes
"""


def build_luau_for_mode(mode: str) -> str:
    if mode == "none":
        return (
            COLLECT_METRICS_LUAU
            + '\nreturn collectDistrictMetrics("none", 0)\n'
        )
    if mode == "lighting":
        return (
            COLLECT_METRICS_LUAU
            + SHADOW_RUN_PREFIX
            + r"""
local t0 = os.clock()
local okP, Presets = pcall(require, game.ReplicatedStorage.Shared.Lighting.Presets)
if not okP then return "REQUIRE_FAILED: " .. tostring(Presets) end
local ok1, e1 = pcall(Presets.setupBase)
if not ok1 then return "BUILD_FAILED: Presets.setupBase: " .. tostring(e1) end
local clk = Presets.DEFAULT_CLOCK or 15.0
game:GetService("Lighting").ClockTime = clk
local ok2, e2 = pcall(Presets.apply, clk)
if not ok2 then return "BUILD_FAILED: Presets.apply: " .. tostring(e2) end
return collectDistrictMetrics("lighting", os.clock() - t0)
"""
            + SHADOW_RUN_SUFFIX
        )
    if mode == "barrier":
        return (
            COLLECT_METRICS_LUAU
            + SHADOW_RUN_PREFIX
            + r"""
local t0 = os.clock()
local Shared = game.ReplicatedStorage.Shared
local f = workspace:FindFirstChild("District")
if not f then return "BUILD_FAILED: District missing for partial barrier rebuild" end
local oldHills = f:FindFirstChild("BackdropHills")
if oldHills then
  if not Shared.Build.Kits:FindFirstChild("BackdropHills") then
    oldHills:Destroy()
    f:SetAttribute("backdropParts", 0)
  end
end
local oldBar = f:FindFirstChild("PerimeterBarrier")
if oldBar then oldBar:Destroy() end
local okB, PerimeterBarrier = pcall(require, Shared.Build.Kits.PerimeterBarrier)
if not okB then return "REQUIRE_FAILED: " .. tostring(PerimeterBarrier) end
local okRun, barParts, barGates, barModel = xpcall(function()
  return PerimeterBarrier.build(f)
end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not okRun then return "BUILD_FAILED: " .. tostring(barParts) end
f:SetAttribute("barrierParts", barParts)
f:SetAttribute("barrierGates", barGates)
if barModel then
  local okS, SignSurface = pcall(require, Shared.Build.Signs.SignSurface)
  if okS then pcall(SignSurface.fixModelSigns, barModel) end
end
return collectDistrictMetrics("barrier", os.clock() - t0)
"""
            + SHADOW_RUN_SUFFIX
        )
    if mode == "streetscape":
        return (
            COLLECT_METRICS_LUAU
            + SHADOW_RUN_PREFIX
            + r"""
local t0 = os.clock()
local Shared = game.ReplicatedStorage.Shared
local f = workspace:FindFirstChild("District")
if not f then return "BUILD_FAILED: District missing for partial streetscape rebuild" end
local oldSs = f:FindFirstChild("Streetscape")
if oldSs then oldSs:Destroy() end
local Geometry = require(Shared.Build.Geometry)
local SignSurface = require(Shared.Build.Signs.SignSurface)
local ExteriorPbr = require(Shared.Build.Materials.ExteriorPbr)
local GeometryAudit = require(Shared.Build.QA.GeometryAudit)
pcall(function()
  local Presets = require(Shared.Lighting.Presets)
  Presets.setupBase()
  local clk = Presets.DEFAULT_CLOCK or 15.0
  game:GetService("Lighting").ClockTime = clk
  Presets.apply(clk)
end)
pcall(function()
  local SsUtil = require(Shared.Build.Streetscape.Util)
  SsUtil.KOREAN_FONT_FAMILY = Geometry.KOREAN_FONT
end)
local okR, Streetscape = pcall(require, Shared.Build.Streetscape)
if not okR then return "REQUIRE_FAILED: " .. tostring(Streetscape) end
local okSs, ssModel, ssStats = xpcall(function()
  return Streetscape.build(f, { seed = 20261216, lampsOnPoles = true, schoolStreets = "overlay" })
end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not okSs then return "BUILD_FAILED: " .. tostring(ssModel) end
if ssModel then pcall(SignSurface.fixModelSigns, ssModel) end
if type(ssStats) == "table" then
  f:SetAttribute("streetscapeParts", ssStats.parts)
  f:SetAttribute("streetscapeBeams", ssStats.beams)
end
pcall(ExteriorPbr.applyRoles, f)
local okW, nTrim, mTrim = pcall(GeometryAudit.trimWalks, f)
if okW then f:SetAttribute("audit_walksTrimmed", nTrim); f:SetAttribute("audit_walkTrimM", math.floor(mTrim * 10) / 10) end
local okL, nLines, mLines = pcall(GeometryAudit.trimLines, f)
if okL then f:SetAttribute("audit_linesTrimmed", nLines); f:SetAttribute("audit_lineTrimM", math.floor(mLines * 10) / 10) end
local okC, nClr = pcall(GeometryAudit.clearRoadway, f)
if okC then f:SetAttribute("audit_polesClearedFromRoad", nClr) end
local okP, nPrp = pcall(GeometryAudit.clearProps, f)
if okP then f:SetAttribute("audit_propsClearedFromRoad", nPrp) end
local seamPrev = f:GetAttribute("audit_seamGaps")
local topoStub = if type(seamPrev) == "number" then { seamGaps = seamPrev } else nil
pcall(GeometryAudit.run, f, topoStub)
return collectDistrictMetrics("streetscape", os.clock() - t0)
"""
            + SHADOW_RUN_SUFFIX
        )
    # full
    return (
        COLLECT_METRICS_LUAU
        + SHADOW_RUN_PREFIX
        + r"""
local t0 = os.clock()
local Shared = game.ReplicatedStorage.Shared
local okR, Builder = pcall(require, Shared.Build.Builder)
if not okR then return "REQUIRE_FAILED: " .. tostring(Builder) end
local ok, err = xpcall(Builder.build, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not ok then return "BUILD_FAILED: " .. tostring(err) end
return collectDistrictMetrics("full", os.clock() - t0)
"""
        + SHADOW_RUN_SUFFIX
    )


def _adler32_lua(b: bytes) -> str:
    a, bb = 1, 0
    for x in b:
        a = (a + x) % 65521
        bb = (bb + a) % 65521
    return f"{len(b)}:{bb:04x}{a:04x}"


def _find_stale_scripts(c: C, candidates: list[str]) -> list[str]:
    """Compare Studio script Source checksums against disk; return paths that drifted from Rojo."""
    code = r"""
local HttpService = game:GetService("HttpService")
local function cksum(s)
  local a, b = 1, 0
  for i = 1, #s do a = (a + string.byte(s, i)) % 65521; b = (b + a) % 65521 end
  return string.format("%d:%04x%04x", #s, b, a)
end
local function walk(root, prefix, out)
  if not root then return end
  if root:IsA("LuaSourceContainer") then out[prefix] = cksum(root.Source) end
  for _, ch in ipairs(root:GetChildren()) do walk(ch, prefix .. "/" .. ch.Name, out) end
end
local out = {}
walk(game.ReplicatedStorage:FindFirstChild("Shared"), "Shared", out)
walk(game.ServerScriptService:FindFirstChild("Server"), "Server", out)
walk(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("Client"), "Client", out)
return HttpService:JSONEncode(out)
"""
    raw = str(c.luau(code, 60))
    try:
        studio = json.loads(raw)
    except Exception:
        return []
    stale: list[str] = []
    for rel in candidates:
        full = os.path.join(ROOT, rel)
        if not os.path.isfile(full):
            continue
        _, path, _ = studio_target(rel)
        key = "/".join(path)
        s_sig = studio.get(key)
        b = open(full, "rb").read()
        if s_sig not in (_adler32_lua(b), _adler32_lua(b.replace(b"\r\n", b"\n"))):
            stale.append(rel)
    return stale


def sync_and_build(
    files: list[str] | None = None,
    changed: bool = False,
    sync_all: bool = False,
    prune: bool = False,
    push: bool = False,
    build: bool = False,
    build_mode: str = "auto",
    zone_box: tuple[float, float, float, float] | None = None,
    client: C | None = None,
) -> dict:
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    man: dict[str, str] = {}
    if os.path.exists(MANIFEST):
        try:
            raw_man = json.load(open(MANIFEST, encoding="utf-8"))
            # Migrate old manifest keys (without src/shared/ prefix) seamlessly
            for k, v in raw_man.items():
                man[normalize_rel(k)] = v
        except Exception:
            man = {}

    mods = all_modules()
    mod_set = set(mods)
    if sync_all:
        todo = mods
    elif files:
        todo = [normalize_rel(f) for f in files if f.strip()]
        todo = [f for f in todo if os.path.isfile(os.path.join(ROOT, f))]
    elif changed:
        todo = [m for m in mods if man.get(m) != sha1_file(m)]
    else:
        todo = []

    deleted = sorted(k for k in list(man.keys()) if k not in mod_set) if prune else []

    own_client = client is None
    c = client or C()
    pushed: list[str] = []
    failed: list[str] = []
    pruned_list: list[str] = []
    build_result_raw = ""
    build_result_json: dict = {}
    resolved_mode = build_mode
    if build and build_mode == "auto":
        resolved_mode = infer_build_mode(todo + deleted)

    try:
        push_list = list(todo) if push else []
        if not push:
            # Rojo live-sync mode: give Rojo a brief beat to flush disk edits to Studio,
            # then verify parity and only patch any stale Source in place (never clone-swapping).
            time.sleep(0.8)
            stale = _find_stale_scripts(c, mods)
            if stale:
                print(f"[sync] rojo-live parity patch for {len(stale)} stale script(s): {', '.join(stale)}")
                push_list = stale
            else:
                print("[sync] rojo-live mode (100% parity verified; build step only)")
            for rel in todo:
                man[rel] = sha1_file(rel)
            for rel in deleted:
                man.pop(rel, None)
            with open(MANIFEST, "w", encoding="utf-8") as fp:
                json.dump(man, fp, indent=0, ensure_ascii=False)

        if push_list:
            batch: list[tuple[str, str]] = []
            size = 0

            def flush() -> None:
                nonlocal batch, size
                if not batch:
                    return
                code = (
                    ENSURE_HEADER
                    + "\n".join(s for s, _ in batch)
                    + "\nreturn tostring(n) .. ' ok; FAILS=' .. HttpService:JSONEncode(fails)"
                )
                res = str(c.luau(code, 600))
                print("[sync] pushed", res[:1500])
                fail_str = res.split("FAILS=", 1)[1] if "FAILS=" in res else ""
                for _, rel in batch:
                    if "FAILS=" in res and rel not in fail_str:
                        man[rel] = sha1_file(rel)
                        pushed.append(rel)
                    else:
                        failed.append(rel)
                batch, size = [], 0

            for rel in push_list:
                with open(os.path.join(ROOT, rel), encoding="utf-8") as fp:
                    src = fp.read()
                root_expr, path, cls = studio_target(rel)
                path_lua = (
                    json.dumps(path, ensure_ascii=False).replace("[", "{").replace("]", "}")
                )
                stmt = (
                    "do local ok, e = pcall(function() "
                    f"local ms = ensure({root_expr}, {path_lua}, {json.dumps(cls)}); "
                    f"setsrc(ms, {long_str(src)}) "
                    "end) "
                    "if ok then n += 1 else table.insert(fails, "
                    f"{json.dumps(rel, ensure_ascii=False)} .. ': ' .. tostring(e)) end end"
                )
                batch.append((stmt, rel))
                size += len(stmt)
                if size > 550000:
                    flush()
            flush()

            if push and deleted:
                prune_stmts = []
                for rel in deleted:
                    root_expr, path, _ = studio_target(rel)
                    find_chain = root_expr
                    for seg in path:
                        find_chain += f":FindFirstChild({json.dumps(seg, ensure_ascii=False)})"
                    prune_stmts.append(
                        f"do local ok, inst = pcall(function() return {find_chain} end) "
                        "if ok and inst then inst:Destroy(); pruned += 1 end end"
                    )
                pcode = "local pruned = 0\n" + "\n".join(prune_stmts) + "\nreturn pruned"
                pres = str(c.luau(pcode, 120))
                print("[sync] pruned", pres, deleted)
                for rel in deleted:
                    man.pop(rel, None)
                    pruned_list.append(rel)

            with open(MANIFEST, "w", encoding="utf-8") as fp:
                json.dump(man, fp, indent=0, ensure_ascii=False)
            print("[sync] files:", ", ".join(push_list) if push_list else "(none)")

        if build:
            print(f"[build] mode={resolved_mode}")
            if resolved_mode == "zone" and zone_box:
                x0, x1, z0, z1 = zone_box
                bcode = (
                    COLLECT_METRICS_LUAU
                    + SHADOW_RUN_PREFIX
                    + f"""
local t0 = os.clock()
local Shared = game.ReplicatedStorage.Shared
local okR, Builder = pcall(require, Shared.Build.Builder)
if not okR then return "REQUIRE_FAILED: " .. tostring(Builder) end
if not Builder.rebuildZone then return "BUILD_FAILED: Builder.rebuildZone missing" end
local ok, err = xpcall(function()
  return Builder.rebuildZone({x0}, {x1}, {z0}, {z1})
end, function(e) return tostring(e) .. "\\n" .. debug.traceback() end)
if not ok then return "BUILD_FAILED: " .. tostring(err) end
return collectDistrictMetrics("zone", os.clock() - t0)
"""
                    + SHADOW_RUN_SUFFIX
                )
            else:
                bcode = build_luau_for_mode(resolved_mode)
            build_result_raw = str(c.luau(bcode, 900))
            print("[build]", build_result_raw[:2000])
            try:
                build_result_json = json.loads(build_result_raw)
            except Exception:
                build_result_json = {"raw": build_result_raw}
    finally:
        if own_client:
            c.close()

    return {
        "pushed": pushed,
        "failed": failed,
        "pruned": pruned_list,
        "buildMode": resolved_mode if build else "skipped",
        "buildRaw": build_result_raw,
        "buildMetrics": build_result_json,
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--files", default="")
    ap.add_argument("--changed", action="store_true")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--prune", action="store_true")
    ap.add_argument("--push", action="store_true", help="Push scripts via MCP (off by default when Rojo is live)")
    ap.add_argument("--build", action="store_true")
    ap.add_argument(
        "--build-mode",
        default="auto",
        choices=["auto", "full", "zone", "lighting", "streetscape", "barrier", "none"],
    )
    ap.add_argument("--zone", default="", help="Zone bounds x0,x1,z0,z1 in meters for --build-mode zone")
    a = ap.parse_args()
    files = [f.strip() for f in a.files.split(",") if f.strip()] if a.files else None
    zbox = None
    if a.zone:
        parts = [float(x.strip()) for x in a.zone.split(",")]
        if len(parts) != 4:
            ap.error("--zone requires x0,x1,z0,z1")
        zbox = (parts[0], parts[1], parts[2], parts[3])
    res = sync_and_build(
        files=files,
        changed=a.changed,
        sync_all=a.all,
        prune=a.prune,
        push=a.push,
        build=a.build,
        build_mode=a.build_mode,
        zone_box=zbox,
    )
    if res["failed"]:
        return 1
    if a.build and (
        res["buildRaw"].startswith("BUILD_FAILED")
        or res["buildRaw"].startswith("REQUIRE_FAILED")
    ):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
