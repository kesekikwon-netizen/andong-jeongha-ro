#!/usr/bin/env py -3
"""One-command lane integration pipeline for Scene 1 (integ/scene1).

Usage:
  py -3 scripts/integrate_lane.py <lane> [--no-merge] [--force] [--views all|day|night|none] [--build-mode auto|full|none] [--playtest]

Examples:
  py -3 scripts/integrate_lane.py baseline --no-merge --build-mode none --playtest
  py -3 scripts/integrate_lane.py nature --playtest
  py -3 scripts/integrate_lane.py facade
  py -3 scripts/integrate_lane.py --poll-all   # integrate every lane branch with new commits

What it does:
  1. Merges scene1/<lane> into integ/scene1 (--no-ff) unless --no-merge.
  2. Runs local checks: stylua --check (changed), selene (changed + regression diff), ci/verify.py (rojo-build + python-selftest).
  3. Syncs changed scripts (shared/server/client) via scripts/studio_sync.py and runs the smallest safe rebuild.
  4. Reads Studio console output via get_console_output.
  5. Checks GeometryAudit hard gates (walkCrossingRoad, poleInRoad, seamGaps, lineThroughJunction, propsOnRoad);
     if ANY hard gate gets worse or the build fails, automatically rolls back git (reset --hard) and restores Studio!
  6. Captures the 8 fixed views from docs/scene1/views.json (day + night) into data/captures/scene1/<lane>/.
  7. Optionally runs a gate playtest to measure memory (MB) and frame time (ms p50/p95/avg).
  8. Appends round metrics to docs/scene1/round_metrics.json and regenerates docs/scene1/metrics.md.
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mcp_driver import C
import studio_sync

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VIEWS_JSON = os.path.join(ROOT, "docs", "scene1", "views.json")
METRICS_JSON = os.path.join(ROOT, "docs", "scene1", "round_metrics.json")
METRICS_MD = os.path.join(ROOT, "docs", "scene1", "metrics.md")
CAPTURES_ROOT = os.path.join(ROOT, "data", "captures", "scene1")

LANES = ("nature", "facade", "signs", "street", "life")
HARD_GATES = (
    "audit_walkCrossingRoad",
    "audit_poleInRoad",
    "audit_seamGaps",
    "audit_lineThroughJunction",
    "audit_propsOnRoad",
)
BUDGET_MIN_PARTS = 120000
BUDGET_MAX_PARTS = 180000
HARD_PART_CAP = 175000


def run_cmd(argv: list[str], timeout_s: float = 300) -> tuple[int, str]:
    proc = subprocess.run(
        argv,
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout_s,
    )
    out = ((proc.stdout or "") + "\n" + (proc.stderr or "")).strip()
    return proc.returncode, out


def git(*args: str) -> tuple[int, str]:
    return run_cmd(["git", *args], timeout_s=120)


def load_rounds() -> list[dict]:
    if not os.path.exists(METRICS_JSON):
        return []
    try:
        return json.load(open(METRICS_JSON, encoding="utf-8"))
    except Exception:
        return []


def save_rounds(rounds: list[dict]) -> None:
    os.makedirs(os.path.dirname(METRICS_JSON), exist_ok=True)
    with open(METRICS_JSON, "w", encoding="utf-8") as fp:
        json.dump(rounds, fp, indent=2, ensure_ascii=False)
    write_metrics_md(rounds)


def last_good_hard_gates(rounds: list[dict]) -> dict[str, int]:
    for r in reversed(rounds):
        if r.get("status") == "ok" and isinstance(r.get("hardGates"), dict):
            return {k: int(r["hardGates"].get(k, 0)) for k in HARD_GATES}
    return {k: 0 for k in HARD_GATES}


def last_good_console_errors(rounds: list[dict]) -> set[str]:
    for r in reversed(rounds):
        if r.get("status") == "ok" and isinstance(r.get("consoleErrorsTail"), list):
            return set(str(x) for x in r["consoleErrorsTail"])
    return set()


def write_metrics_md(rounds: list[dict]) -> None:
    lines = [
        "# Scene 1 Integration Round Metrics",
        "",
        f"Budget (Standing Orders Rule 12): District BaseParts `{BUDGET_MIN_PARTS:,}` – `{BUDGET_MAX_PARTS:,}`, StreamingEnabled + Model LOD.",
        "",
        "| Round | Time (KST) | Lane | Commit | Status | BuildMode | Build(s) | BaseParts | MeshParts | Descendants | Hard Gates | Mem(MB) | Frame p50/p95(ms) |",
        "|---:|---|---|---|---|---|---:|---:|---:|---:|---|---:|---|",
    ]
    for idx, r in enumerate(rounds, 1):
        hg = r.get("hardGates") or {}
        hg_str = "/".join(str(hg.get(k, "?")) for k in HARD_GATES)
        pt = r.get("playtest") or {}
        mem = pt.get("clientTotalMemoryMb") or pt.get("serverTotalMemoryMb") or "-"
        ft = (
            f"{pt.get('frameP50Ms')}/{pt.get('frameP95Ms')}"
            if pt.get("frameP50Ms") is not None
            else "-"
        )
        lines.append(
            f"| {idx} | {r.get('timestamp', '')[:19]} | `{r.get('lane')}` | `{r.get('commit', '')[:7]}` | "
            f"**{r.get('status')}** | {r.get('buildMode', '-')} | {r.get('buildSeconds', '-')} | "
            f"{r.get('baseParts', 0):,} | {r.get('meshParts', 0):,} | {r.get('descendants', 0):,} | "
            f"`{hg_str}` | {mem} | {ft} |"
        )
    if rounds:
        latest = rounds[-1]
        bd = latest.get("partBreakdown") or {}
        if bd:
            lines.extend(["", "## Latest Subsystem Part Breakdown", ""])
            lines.append("| Subsystem | BaseParts | Share |")
            lines.append("|---|---:|---:|")
            total = max(1, int(latest.get("baseParts") or 1))
            for k, v in sorted(bd.items(), key=lambda kv: -kv[1]):
                lines.append(f"| `{k}` | {v:,} | {v * 100.0 / total:.1f}% |")
        bp = int(latest.get("baseParts") or 0)
        if bp > BUDGET_MAX_PARTS:
            lines.extend(
                [
                    "",
                    f"> **OVER BUDGET ({bp:,} > {BUDGET_MAX_PARTS:,})** — Enable `Workspace.StreamingEnabled = true`, "
                    "group static block buildings into `ModelLevelOfDetail = Enum.ModelLevelOfDetail.SLIM` (requires cloud-saved place + Team Create + Edit-baked build), "
                    "and merge repeated small kit props (`WindowKit`, `DetailProps`, `Streetscape`) into instanced MeshParts.",
                ]
            )
    with open(METRICS_MD, "w", encoding="utf-8") as fp:
        fp.write("\n".join(lines) + "\n")


def set_edit_lighting(c: C, clock_hour: float, night_on: bool) -> str:
    body = f"""
local Lighting = game:GetService("Lighting")
local Shared = __runShared
local okP, Presets = pcall(require, Shared.Lighting.Presets)
if not okP then
  return "LIGHTING_VERIFY_FAILED: require Presets failed: " .. tostring(Presets)
end
local okBase, errBase = pcall(Presets.setupBase)
if not okBase then
  return "LIGHTING_VERIFY_FAILED: setupBase failed: " .. tostring(errBase)
end
Lighting.ClockTime = {clock_hour}
local okApp, errApp = pcall(Presets.apply, {clock_hour})
if not okApp then
  return "LIGHTING_VERIFY_FAILED: apply failed: " .. tostring(errApp)
end
local okN, NightLights = pcall(require, Shared.NightLights)
local lit = -1
if okN and NightLights.preview then
  local okPrev, res = pcall(NightLights.preview, {"true" if night_on else "false"})
  if okPrev and type(res) == "number" then lit = res end
end
local enabledNightLights = 0
if not {"true" if night_on else "false"} then
  local CS = game:GetService("CollectionService")
  local district = workspace:FindFirstChild("District")
  if district then
    for _, extra in ipairs(district:GetChildren()) do
      if extra.Name == "RoNightGateFill" then
        extra:Destroy()
      end
    end
    for _, d in ipairs(district:GetDescendants()) do
      if d:IsA("Attachment") and (d.Name == "RoLampPoolAttach" or d.Name == "RoShopSpillAttach") then
        d:Destroy()
      elseif d:IsA("Light") then
        if CS:HasTag(d, "NightLight") or d.Name == "RoLampRoadPool" or d.Name == "RoShopSpill" or d.Name == "LampLight" or d.Name == "HeadLight" then
          d.Enabled = false
        end
      end
    end
  end
  for _, lens in ipairs(CS:GetTagged("NightLens")) do
    if lens:IsA("BasePart") then
      lens.Material = Enum.Material.SmoothPlastic
    end
  end
  for _, board in ipairs(CS:GetTagged("SignSurfaceFixed")) do
    for _, g in ipairs(board:GetChildren()) do
      if g:IsA("SurfaceGui") then
        g.LightInfluence = 1
        g.Brightness = 1
      end
    end
  end
  -- Verify zero night street/spill lights remain enabled in daytime
  if district then
    for _, d in ipairs(district:GetDescendants()) do
      if d:IsA("Light") and d.Enabled then
        if CS:HasTag(d, "NightLight") or d.Name == "RoLampRoadPool" or d.Name == "RoShopSpill" or d.Name == "LampLight" or d.Name == "HeadLight" then
          enabledNightLights += 1
        end
      end
    end
  end
end
task.wait(0.35)
local expected = Presets.presetAt({clock_hour})
local diffs = {{}}
local function cmpC3(label, got, exp)
  if math.abs(got.R - exp.R) > 0.015 or math.abs(got.G - exp.G) > 0.015 or math.abs(got.B - exp.B) > 0.015 then
    table.insert(diffs, string.format("%s got=(%.0f,%.0f,%.0f) exp=(%.0f,%.0f,%.0f)",
      label, got.R*255, got.G*255, got.B*255, exp.R*255, exp.G*255, exp.B*255))
  end
end
local function cmpNum(label, got, exp)
  if math.abs(got - exp) > 0.015 then
    table.insert(diffs, string.format("%s got=%.3f exp=%.3f", label, got, exp))
  end
end
cmpC3("Ambient", Lighting.Ambient, expected.ambient)
cmpC3("OutdoorAmbient", Lighting.OutdoorAmbient, expected.outdoorAmbient)
cmpNum("Exposure", Lighting.ExposureCompensation, expected.exposureCompensation)
cmpNum("Brightness", Lighting.Brightness, expected.brightness)
local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
if cc then
  cmpNum("CC.Contrast", cc.Contrast, expected.ccContrast)
end
if (not {"true" if night_on else "false"}) and enabledNightLights > 0 then
  table.insert(diffs, string.format("enabledNightLights=%d (expected 0 by day)", enabledNightLights))
end
if #diffs > 0 then
  return "LIGHTING_VERIFY_FAILED: " .. table.concat(diffs, "; ")
end
return string.format("clock=%.1f night=%s litWindows=%d enabledNightLights=%d amb=(%.0f,%.0f,%.0f) exp=%.2f verified=ok",
  Lighting.ClockTime, tostring({"true" if night_on else "false"}), lit, enabledNightLights,
  Lighting.Ambient.R*255, Lighting.Ambient.G*255, Lighting.Ambient.B*255, Lighting.ExposureCompensation)
"""
    code = studio_sync.SHADOW_RUN_PREFIX + body + studio_sync.SHADOW_RUN_SUFFIX
    res = str(c.luau(code, 120))
    if "LIGHTING_VERIFY_FAILED" in res or "BUILD_FAILED" in res:
        raise RuntimeError(res)
    return res


def wait_fonts(c: C) -> str:
    code = """
local CP = game:GetService("ContentProvider")
local t = os.clock()
local q0 = CP.RequestQueueSize
pcall(function()
  CP:PreloadAsync({
    "rbxasset://fonts/families/NotoSansCJKFallback.json",
    "rbxassetid://123924484074402",
  })
end)
while CP.RequestQueueSize > 0 and os.clock() - t < 15 do
  task.wait(0.25)
end
local sguiCount = 0
local district = workspace:FindFirstChild("District")
if district then
  for _, d in ipairs(district:GetDescendants()) do
    if d:IsA("SurfaceGui") then
      sguiCount += 1
    end
  end
end
task.wait(1.5)
return string.format("q0=%d q1=%d sgui=%d waited=%.1fs", q0, CP.RequestQueueSize, sguiCount, os.clock() - t)
"""
    return str(c.luau(code, 60))


def capture_scene_views(c: C, out_dir: str, which: str) -> list[str]:
    if which == "none":
        return []
    views_doc = json.load(open(VIEWS_JSON, encoding="utf-8"))
    day_hour = float(views_doc.get("dayClockTime", 14.5))
    night_hour = float(views_doc.get("nightClockTime", 22.0))
    os.makedirs(out_dir, exist_ok=True)
    saved: list[str] = []

    print("[capture] waiting for fonts:", wait_fonts(c))
    modes = []
    if which in ("all", "day"):
        modes.append(("day", day_hour, False))
    if which in ("all", "night"):
        modes.append(("night", night_hour, True))

    try:
        for suffix, hour, is_night in modes:
            print(f"[capture] lighting -> {suffix}:", set_edit_lighting(c, hour, is_night))
            # Warm-up pass on v02 (closest shopfront signs) so SurfaceGui CJK font glyphs rasterize before real captures
            if suffix == "day" and len(views_doc["views"]) >= 2:
                wv = views_doc["views"][1]
                warm_path = os.path.join(out_dir, "_warmup.png")
                c.capture(wv["cameraStuds"], wv["lookAtStuds"], warm_path)
                time.sleep(0.8)
                try:
                    os.remove(warm_path)
                except OSError:
                    pass
            for v in views_doc["views"]:
                vid = v["id"]
                cam = v["cameraStuds"]
                look = v["lookAtStuds"]
                out_path = os.path.join(out_dir, f"{vid}_{suffix}.png")
                res = c.capture(cam, look, out_path)
                if res == out_path and os.path.isfile(out_path):
                    saved.append(os.path.relpath(out_path, ROOT).replace(os.sep, "/"))
                    print(f"  [ok] {vid}_{suffix}.png")
                else:
                    print(f"  [warn] {vid}_{suffix}.png -> {str(res)[:200]}")
    finally:
        # Always restore Edit mode to daytime after capturing
        print("[capture] restore day lighting:", set_edit_lighting(c, day_hour, False))
    return saved


def run_gate_playtest(c: C) -> dict:
    """Start Play mode, wait for gate spawn, measure Client+Server memory and frame time at gate, stop Play."""
    print("[playtest] starting Play mode...")
    c.call("start_stop_play", {"is_start": True}, timeout=120)
    result: dict = {}
    try:
        # Wait until Client DataModel is available (server builds District on start, ~15-35s)
        deadline = time.time() + 120
        ready = False
        while time.time() < deadline:
            st = c.text(c.call("get_studio_state", {}, timeout=30))
            if "Client" in st and "Server" in st:
                ready = True
                break
            time.sleep(2.0)
        if not ready:
            return {"error": "PLAY_DATAMODEL_TIMEOUT"}

        # Wait on Server until District builtAt attribute is set (server build complete)
        wait_server = r"""
local t0 = os.clock()
while os.clock() - t0 < 90 do
  local d = workspace:FindFirstChild("District")
  if d and d:GetAttribute("builtAt") then
    local Stats = game:GetService("Stats")
    return game:GetService("HttpService"):JSONEncode({
      waitedSec = math.floor((os.clock() - t0) * 10) / 10,
      serverTotalMemoryMb = math.floor(Stats:GetTotalMemoryUsageMb() * 10) / 10,
      instanceCount = Stats.InstanceCount,
      primitivesCount = Stats.PrimitivesCount,
      districtParts = #d:GetDescendants(),
    })
  end
  task.wait(0.5)
end
return '{"error":"SERVER_BUILD_TIMEOUT"}'
"""
        s_raw = c.text(
            c.call(
                "execute_luau",
                {"code": wait_server, "datamodel_type": "Server", "timeout": 120},
                timeout=130,
            )
        )
        print("[playtest] server:", s_raw[:400])
        try:
            result.update(json.loads(s_raw))
        except Exception:
            result["serverRaw"] = s_raw[:400]

        # Measure Client frame time + memory at gate (90 frames of RenderStepped)
        client_probe = r"""
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local lp = Players.LocalPlayer
local char = lp and (lp.Character or lp.CharacterAdded:Wait())
local hrp = char and char:WaitForChild("HumanoidRootPart", 10)
-- Warmup 30 frames after spawn
for _ = 1, 30 do RunService.RenderStepped:Wait() end

local dts = {}
local nFrames = 90
for i = 1, nFrames do
  local dt = RunService.RenderStepped:Wait()
  dts[i] = dt * 1000
end
table.sort(dts)
local sum = 0
for _, v in ipairs(dts) do sum += v end
local avg = sum / nFrames
local p50 = dts[math.max(1, math.floor(nFrames * 0.5))]
local p95 = dts[math.max(1, math.floor(nFrames * 0.95))]
local pmax = dts[nFrames]

local memCats = {}
for _, tag in ipairs({
  Enum.DeveloperMemoryTag.GraphicsParts,
  Enum.DeveloperMemoryTag.GraphicsMeshParts,
  Enum.DeveloperMemoryTag.GraphicsTexture,
  Enum.DeveloperMemoryTag.GraphicsTextureCharacter,
  Enum.DeveloperMemoryTag.Instances,
  Enum.DeveloperMemoryTag.PhysicsParts,
  Enum.DeveloperMemoryTag.Script,
  Enum.DeveloperMemoryTag.Gui,
}) do
  local okM, val = pcall(function() return Stats:GetMemoryUsageMbForTag(tag) end)
  if okM then memCats[tag.Name] = math.floor(val * 10) / 10 end
end

local posM = nil
if hrp then
  local spm = 3.5714
  posM = {
    math.floor(hrp.Position.X / spm * 10) / 10,
    math.floor(hrp.Position.Y / spm * 10) / 10,
    math.floor(hrp.Position.Z / spm * 10) / 10,
  }
end

return HttpService:JSONEncode({
  playerPosM = posM,
  framesSampled = nFrames,
  frameAvgMs = math.floor(avg * 100) / 100,
  frameP50Ms = math.floor(p50 * 100) / 100,
  frameP95Ms = math.floor(p95 * 100) / 100,
  frameMaxMs = math.floor(pmax * 100) / 100,
  fpsP50 = math.floor((1000 / math.max(0.1, p50)) * 10) / 10,
  clientTotalMemoryMb = math.floor(Stats:GetTotalMemoryUsageMb() * 10) / 10,
  clientMemoryByTagMb = memCats,
  clientDrawCalls = Stats.SceneDrawcallCount,
  clientTriangles = Stats.SceneTriangleCount,
})
"""
        c_raw = c.text(
            c.call(
                "execute_luau",
                {"code": client_probe, "datamodel_type": "Client", "timeout": 60},
                timeout=80,
            )
        )
        print("[playtest] client:", c_raw[:800])
        try:
            result.update(json.loads(c_raw))
        except Exception:
            result["clientRaw"] = c_raw[:400]

        play_console = c.text(c.call("get_console_output", {}, timeout=30))
        play_errors = [
            ln.strip()
            for ln in play_console.splitlines()
            if any(tok in ln for tok in ("Error", "failed:", "attempt to", "Infinite yield"))
        ]
        result["playConsoleErrorCount"] = len(play_errors)
        result["playConsoleErrorsTail"] = play_errors[-10:]
    finally:
        print("[playtest] stopping Play mode...")
        c.call("start_stop_play", {"is_start": False}, timeout=90)
        time.sleep(2.0)
    return result


def run_checks(changed_files: list[str]) -> dict:
    luau_changed = [
        f
        for f in changed_files
        if (f.endswith(".luau") or f.endswith(".lua"))
        and os.path.isfile(os.path.join(ROOT, f))
    ]
    checks: dict = {
        "changedLuauCount": len(luau_changed),
        "styluaChanged": "skipped",
        "seleneChanged": "skipped",
        "seleneChangedErrors": 0,
        "verifyRojoSelftest": "skipped",
    }
    if luau_changed:
        rc_s, out_s = run_cmd(["stylua", "--check", *luau_changed], timeout_s=60)
        checks["styluaChanged"] = "ok" if rc_s == 0 else "fail"
        if rc_s != 0:
            checks["styluaTail"] = out_s[-800:]

        rc_l, out_l = run_cmd(["selene", *luau_changed], timeout_s=60)
        err_match = re.search(r"(\d+)\s+errors", out_l)
        n_err = int(err_match.group(1)) if err_match else (0 if rc_l == 0 else 1)
        checks["seleneChanged"] = "ok" if n_err == 0 else "fail"
        checks["seleneChangedErrors"] = n_err
        if rc_l != 0:
            checks["seleneTail"] = out_l[-800:]

    rc_v, out_v = run_cmd(
        [sys.executable, "ci/verify.py", "--skip", "stylua,selene"], timeout_s=300
    )
    checks["verifyRojoSelftest"] = "ok" if rc_v == 0 else "fail"
    if rc_v != 0:
        checks["verifyTail"] = out_v[-1200:]
    return checks


def integrate_one(
    lane: str,
    no_merge: bool = False,
    force: bool = False,
    views_mode: str = "all",
    build_mode: str = "auto",
    zone_box: tuple[float, float, float, float] | None = None,
    do_playtest: bool = False,
    push_scripts: bool = False,
) -> int:
    # Fix 1 (verdict_integ_1): Refuse to start when working tree is dirty so rollback cannot destroy uncommitted wiring.
    _, dirty = git("status", "--porcelain")
    if dirty.strip():
        print(
            "[ERROR] Working tree is not clean. Commit or clean changes before running integrate_lane.py:\n"
            + dirty
        )
        return 2

    ts = datetime.datetime.now().astimezone().isoformat()
    rounds = load_rounds()
    prev_gates = last_good_hard_gates(rounds)
    prev_console_errors = last_good_console_errors(rounds)

    _, prev_head = git("rev-parse", "HEAD")
    prev_head = prev_head.strip()
    changed_files: list[str] = []
    merged = False

    if not no_merge:
        branch = f"scene1/{lane}"
        rc_cnt, cnt_str = git("rev-list", "--count", f"HEAD..{branch}")
        if rc_cnt != 0:
            print(f"[error] branch {branch} not found: {cnt_str}")
            return 2
        ahead = int(cnt_str.strip() or "0")
        if ahead == 0 and not force:
            print(f"[skip] {branch}: 0 new commits ahead of integ/scene1")
            return 0
        # Fix 3 (verdict_integ_1): Use merge-base diff (HEAD...branch) so only files touched by the lane are checked/rebuilt.
        _, diff_out = git("diff", "--name-only", f"HEAD...{branch}")
        changed_files = [ln.strip() for ln in diff_out.splitlines() if ln.strip()]
        print(f"[merge] merging {branch} ({ahead} commit(s), {len(changed_files)} file(s))...")
        rc_m, out_m = git(
            "merge",
            "--no-ff",
            branch,
            "-m",
            f"merge({lane}): integrate {branch} into integ/scene1",
        )
        if rc_m != 0:
            print(f"[CONFLICT] merge failed for {branch}:\n{out_m}")
            git("merge", "--abort")
            rounds.append(
                {
                    "timestamp": ts,
                    "lane": lane,
                    "commit": prev_head,
                    "status": "merge_conflict",
                    "error": out_m[-1000:],
                }
            )
            save_rounds(rounds)
            return 1
        merged = True

    _, cur_head = git("rev-parse", "HEAD")
    cur_head = cur_head.strip()

    # Run checks
    checks = run_checks(changed_files)
    print("[checks]", json.dumps(checks, ensure_ascii=False))
    if (
        checks["verifyRojoSelftest"] != "ok"
        or checks["seleneChangedErrors"] > 0
        or checks["styluaChanged"] == "fail"
    ):
        reason = (
            "rojo/selftest failed"
            if checks["verifyRojoSelftest"] != "ok"
            else (
                "selene errors in changed files"
                if checks["seleneChangedErrors"] > 0
                else "stylua formatting failed in changed files"
            )
        )
        print(f"[ROLLBACK] {reason}")
        if merged:
            git("reset", "--hard", prev_head)
        rounds.append(
            {
                "timestamp": ts,
                "lane": lane,
                "commit": cur_head,
                "status": "rolled_back_checks",
                "reason": reason,
                "checks": checks,
            }
        )
        save_rounds(rounds)
        return 1

    # Sync (Rojo-live build-only by default) + minimal rebuild + console + hard gate check + captures
    c = C()
    try:
        resolved_mode = build_mode
        if build_mode == "auto":
            resolved_mode = (
                studio_sync.infer_build_mode(changed_files) if changed_files else "none"
            )
        sync_res = studio_sync.sync_and_build(
            files=changed_files if changed_files else None,
            changed=not bool(changed_files),
            prune=True,
            push=push_scripts,
            build=True,
            build_mode=resolved_mode,
            zone_box=zone_box,
            client=c,
        )
        console_text = c.text(c.call("get_console_output", {}, timeout=30))
        console_lines = [ln.strip() for ln in console_text.splitlines() if ln.strip()]
        console_errors = [
            ln
            for ln in console_lines
            if any(k in ln for k in ("BUILD_FAILED", "REQUIRE_FAILED", "failed:", "Error"))
        ]
        new_console_errors = [e for e in console_errors if e not in prev_console_errors]

        bm = sync_res.get("buildMetrics") or {}
        raw = sync_res.get("buildRaw") or ""
        build_failed = (
            raw.startswith("BUILD_FAILED")
            or raw.startswith("REQUIRE_FAILED")
            or ("error" in bm)
        )

        # Fix 2 (verdict_integ_1): Missing hard gate metric (-1 or None) MUST fail the round.
        cur_gates: dict[str, int | None] = {}
        regressions = []
        if not build_failed:
            for k in HARD_GATES:
                val = bm.get(k)
                if val is None or (isinstance(val, (int, float)) and int(val) < 0):
                    cur_gates[k] = None
                    regressions.append(f"{k}: MISSING")
                else:
                    iv = int(val)
                    cur_gates[k] = iv
                    if iv > prev_gates.get(k, 0):
                        regressions.append(f"{k}: {prev_gates.get(k, 0)} -> {iv}")

        # Hard part cap (director order_integ_now): ANY merge pushing District BaseParts > 175,000 fails the round.
        bp_val = bm.get("baseParts")
        if not build_failed and isinstance(bp_val, (int, float)) and int(bp_val) > HARD_PART_CAP:
            regressions.append(f"baseParts: {int(bp_val)} > HARD_PART_CAP {HARD_PART_CAP}")

        # Hard gate (director seokmi_missing): every expected apartment complex & bay must build (no silent site drop).
        if not build_failed:
            exp_sites = bm.get("apartmentSitesExpected")
            built_sites = bm.get("apartmentSitesBuilt")
            exp_bays = bm.get("apartmentBaysExpected")
            built_bays = bm.get("apartmentBaysBuilt")
            if isinstance(exp_sites, (int, float)) and int(exp_sites) > 0:
                if not isinstance(built_sites, (int, float)) or int(built_sites) < int(exp_sites):
                    regressions.append(f"apartmentSitesBuilt: {built_sites} < expected {int(exp_sites)}")
            if isinstance(exp_bays, (int, float)) and int(exp_bays) > 0:
                if not isinstance(built_bays, (int, float)) or int(built_bays) < int(exp_bays):
                    regressions.append(f"apartmentBaysBuilt: {built_bays} < expected {int(exp_bays)}")

        if build_failed or regressions or new_console_errors:
            reasons = []
            if build_failed:
                reasons.append(f"build failed: {raw[:400]}")
            if regressions:
                reasons.append(f"hard gate regression: {', '.join(regressions)}")
            if new_console_errors:
                reasons.append(f"new console errors ({len(new_console_errors)}): {new_console_errors[0][:200]}")
            reason = " | ".join(reasons)
            print(f"[ROLLBACK] {reason}")
            if merged:
                git("reset", "--hard", prev_head)
                studio_sync.sync_and_build(
                    files=changed_files if changed_files else None,
                    changed=True,
                    prune=True,
                    push=push_scripts,
                    build=True,
                    build_mode="full" if resolved_mode != "lighting" else "lighting",
                    client=c,
                )
            rounds.append(
                {
                    "timestamp": ts,
                    "lane": lane,
                    "commit": cur_head,
                    "status": "rolled_back_gate",
                    "reason": reason,
                    "hardGates": cur_gates,
                    "prevHardGates": prev_gates,
                    "checks": checks,
                    "newConsoleErrors": new_console_errors[-10:],
                    "consoleErrorsTail": console_errors[-10:],
                }
            )
            save_rounds(rounds)
            return 1

        # Capture 8 views (day + night)
        cap_dir = os.path.join(CAPTURES_ROOT, lane)
        captured = capture_scene_views(c, cap_dir, views_mode)

        # Optional playtest at gate
        playtest_info = run_gate_playtest(c) if do_playtest else {}

        entry = {
            "timestamp": ts,
            "lane": lane,
            "commit": cur_head,
            "mergedFrom": f"scene1/{lane}" if merged else None,
            "changedFiles": changed_files,
            "status": "ok",
            "buildMode": sync_res.get("buildMode"),
            "buildSeconds": bm.get("buildSeconds"),
            "baseParts": bm.get("baseParts"),
            "meshParts": bm.get("meshParts"),
            "descendants": bm.get("descendants"),
            "partBreakdown": bm.get("partBreakdown"),
            "hardGates": cur_gates,
            "infoAudit": {
                "sidewalkOnRoad": bm.get("audit_sidewalkOnRoad"),
                "firstOverlap": bm.get("audit_firstOverlap"),
                "walksTrimmed": bm.get("audit_walksTrimmed"),
                "linesTrimmed": bm.get("audit_linesTrimmed"),
                "backdropParts": bm.get("backdropParts"),
                "barrierParts": bm.get("barrierParts"),
            },
            "checks": checks,
            "captures": captured,
            "playtest": playtest_info,
            "consoleErrorsTail": console_errors[-10:],
        }
        rounds.append(entry)
        save_rounds(rounds)
        print(
            f"[DONE] lane={lane} parts={entry['baseParts']} desc={entry['descendants']} "
            f"build={entry['buildSeconds']}s ({entry['buildMode']}) captures={len(captured)}"
        )
        return 0
    finally:
        c.close()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("lane", nargs="?", default="")
    ap.add_argument("--no-merge", action="store_true")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--views", default="all", choices=["all", "day", "night", "none"])
    ap.add_argument(
        "--build-mode",
        default="auto",
        choices=["auto", "full", "zone", "lighting", "streetscape", "barrier", "none"],
    )
    ap.add_argument("--zone", default="", help="Zone bounds x0,x1,z0,z1 in meters for --build-mode zone")
    ap.add_argument("--playtest", action="store_true")
    ap.add_argument("--push", action="store_true", help="Push scripts via MCP (off by default with Rojo)")
    ap.add_argument("--poll-all", action="store_true")
    a = ap.parse_args()

    zbox = None
    if a.zone:
        parts = [float(x.strip()) for x in a.zone.split(",")]
        if len(parts) != 4:
            ap.error("--zone requires x0,x1,z0,z1")
        zbox = (parts[0], parts[1], parts[2], parts[3])

    if a.poll_all:
        rc_total = 0
        for ln in LANES:
            rc = integrate_one(
                ln,
                no_merge=False,
                force=False,
                views_mode=a.views,
                build_mode=a.build_mode,
                zone_box=zbox,
                do_playtest=a.playtest,
                push_scripts=a.push,
            )
            if rc != 0:
                rc_total = rc
        return rc_total

    if not a.lane:
        ap.error("Provide <lane> or --poll-all")
    return integrate_one(
        a.lane,
        no_merge=a.no_merge,
        force=a.force,
        views_mode=a.views,
        build_mode=a.build_mode,
        zone_box=zbox,
        do_playtest=a.playtest,
        push_scripts=a.push,
    )


if __name__ == "__main__":
    sys.exit(main())
