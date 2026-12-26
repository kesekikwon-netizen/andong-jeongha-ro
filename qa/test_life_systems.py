"""Automated engineering & content verification suite for lane `life`."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

BANNED_AUDIO_IDS = {
    "98292182866245",
    "87317279194053",
    "135085025171496",
    "82615619091463",
    "111154292786687",
    "133687456650659",
    "103063094374642",
    "83590661139010",
    "121617932377026",
}

LIFE_LUAU_FILES = [
    "src/shared/Lighting/Quality.luau",
    "src/shared/Lighting/Presets.luau",
    "src/shared/DayCycle.luau",
    "src/shared/NightLights.luau",
    "src/shared/Traffic.luau",
    "src/shared/Build/Streetscape/Vehicles.luau",
    "src/shared/Audio/Catalog.luau",
    "src/shared/Audio/SoundGraph.luau",
    "src/client/Audio/Soundscape.luau",
    "src/client/Audio/Footsteps.luau",
    "src/client/Audio/init.luau",
    "src/shared/People/Archetypes.luau",
    "src/shared/People/AnimGraph.luau",
    "src/shared/People/Planner.luau",
    "src/shared/People/CrossingState.luau",
    "src/client/People/Crowd.luau",
    "src/client/People/init.luau",
]


def check_strict_headers() -> list[str]:
    errs: list[str] = []
    for rel in LIFE_LUAU_FILES:
        p = ROOT / rel
        if not p.exists():
            errs.append(f"missing expected life file: {rel}")
            continue
        first_line = p.read_text(encoding="utf-8").splitlines()[0].strip()
        if first_line != "--!strict":
            errs.append(f"{rel}: first line must be --!strict (got {first_line!r})")
    return errs


def check_uploads_sha_sync() -> list[str]:
    errs: list[str] = []
    manifest_p = ROOT / "assets/blender/life/exports/manifest.json"
    uploads_p = ROOT / "docs/scene1/uploads_life.md"
    manifest = json.loads(manifest_p.read_text(encoding="utf-8"))
    uploads_text = uploads_p.read_text(encoding="utf-8")

    for rec in manifest:
        kind = rec["kind"]
        for key in ("lod0_sha256", "lod1_sha256"):
            sha = rec[key]
            if sha not in uploads_text:
                errs.append(f"uploads_life.md missing {kind} {key}={sha}")
        render = ROOT / f"assets/blender/life/renders/vehicle_{kind}_views.png"
        if not render.exists() or render.stat().st_size < 10_000:
            errs.append(f"missing or empty 3/4 view render: {render.name}")

    for lineup in ("lineup_core_with_170cm.png", "lineup_extra_with_170cm.png"):
        p = ROOT / "assets/blender/life/renders" / lineup
        if not p.exists() or p.stat().st_size < 10_000:
            errs.append(f"missing or empty lineup render: {lineup}")
    return errs


def check_audio_provenance_and_modern_api() -> list[str]:
    errs: list[str] = []
    catalog_text = (ROOT / "src/shared/Audio/Catalog.luau").read_text(encoding="utf-8")
    sources_text = (ROOT / "docs/scene1/audio_sources_life.md").read_text(encoding="utf-8")

    for bad_id in BANNED_AUDIO_IDS:
        if bad_id in catalog_text:
            errs.append(f"Catalog.luau still contains banned user-uploaded audio id {bad_id}")

    if "ProSoundEffects" not in sources_text:
        errs.append("audio_sources_life.md missing ProSoundEffects attribution")

    for rel in (
        "src/shared/Audio/SoundGraph.luau",
        "src/client/Audio/Soundscape.luau",
        "src/client/Audio/Footsteps.luau",
    ):
        txt = (ROOT / rel).read_text(encoding="utf-8")
        if 'Instance.new("Sound")' in txt or 'Instance.new("SoundGroup")' in txt:
            errs.append(f"{rel} uses legacy Sound/SoundGroup instead of Audio API")
        if "PlayLocalSound" in txt:
            errs.append(f"{rel} uses legacy SoundService:PlayLocalSound")

    footsteps = (ROOT / "src/client/Audio/Footsteps.luau").read_text(encoding="utf-8")
    if "CharacterRemoving" not in footsteps:
        errs.append("Footsteps.luau missing CharacterRemoving cleanup hook")
    return errs


def check_people_r15_and_animgraph() -> list[str]:
    errs: list[str] = []
    arch = (ROOT / "src/shared/People/Archetypes.luau").read_text(encoding="utf-8")
    graph = (ROOT / "src/shared/People/AnimGraph.luau").read_text(encoding="utf-8")
    crowd = (ROOT / "src/client/People/Crowd.luau").read_text(encoding="utf-8")
    planner = (ROOT / "src/shared/People/Planner.luau").read_text(encoding="utf-8")

    for token in ("HumanoidRootPart", "Humanoid", "Animator", "Motor6D", "UpperTorso", "LowerTorso", "elder"):
        if token not in arch:
            errs.append(f"Archetypes.luau missing required R15/role token: {token}")

    for token in ("LoadAnimation", "SetParameter", "AdjustSpeed", "BASE_WALK_MPS", "look_around", "wave"):
        if token not in graph:
            errs.append(f"AnimGraph.luau missing required Animation Graph/Animator token: {token}")

    # Parameter count <= 8
    m = re.search(r"AnimGraph\.PARAMETERS\s*=\s*table\.freeze\(\{(.*?)\}\)", graph, re.S)
    if not m:
        errs.append("AnimGraph.luau missing AnimGraph.PARAMETERS table")
    else:
        params = re.findall(r'"([A-Za-z0-9_]+)"', m.group(1))
        if not (1 <= len(params) <= 8):
            errs.append(f"AnimGraph.PARAMETERS count {len(params)} out of range 1..8")

    for token in ("--!native", "AnimGraph", "BulkMoveTo", "Crowd.stop", "gridCells", "avgStepMs"):
        if token not in crowd:
            errs.append(f"Crowd.luau missing required token: {token}")

    if '"elder"' not in planner:
        errs.append("Planner.luau missing elder schedule")
    return errs


def check_night_lighting_and_curb_parking() -> list[str]:
    errs: list[str] = []
    night = (ROOT / "src/shared/NightLights.luau").read_text(encoding="utf-8")
    presets = (ROOT / "src/shared/Lighting/Presets.luau").read_text(encoding="utf-8")
    quality = (ROOT / "src/shared/Lighting/Quality.luau").read_text(encoding="utf-8")
    vehicles = (ROOT / "src/shared/Build/Streetscape/Vehicles.luau").read_text(encoding="utf-8")
    traffic = (ROOT / "src/shared/Traffic.luau").read_text(encoding="utf-8")

    for token in (
        "RoLampRoadPool",
        "RoNightShopSpill",
        "stepLightFades",
        "FADE_BAND_M",
        "NightLights.stop",
        "CarGlass",
        "CurbParkedVehicles",
    ):
        if token not in night:
            errs.append(f"NightLights.luau missing required token: {token}")

    shop_glass_fn = re.search(
        r"local function considerShopGlass\(.*?\nend\n",
        night,
        re.S,
    )
    if not shop_glass_fn or "isVehicleOrPedPart" not in shop_glass_fn.group(0):
        errs.append("NightLights.luau considerShopGlass must guard against vehicle/car glass (CarGlass / CurbParkedVehicles)")

    if "if previewMode then 68" in night:
        errs.append("NightLights.luau still diverges preview vs play maxActiveLamps")

    for token in (
        "BarrierHorizon",
        "PerimeterBarrier",
        "Presets.setWetness",
        "exposureCompensation = 0.18",
        "atmosphereDensity = 0.15",
    ):
        if token not in presets:
            errs.append(f"Presets.luau missing Pass 3 / night sync token: {token}")

    if "Quality.stopMonitor" not in quality:
        errs.append("Quality.luau missing Quality.stopMonitor cleanup")

    for token in ("planCurbParked", "buildCurbParked", "ensureCurbParked", "SchoolEast", "crossPts", "drivewayPts"):
        if token not in vehicles:
            errs.append(f"Vehicles.luau missing curb parking token: {token}")

    for token in ("GateBarrierArm", "stepGateBarriers", "Traffic.stop"):
        if token not in traffic:
            errs.append(f"Traffic.luau missing token: {token}")
    return errs


def main() -> int:
    all_errors: list[str] = []
    checks = [
        ("strict_headers", check_strict_headers),
        ("uploads_sha_sync", check_uploads_sha_sync),
        ("audio_provenance", check_audio_provenance_and_modern_api),
        ("people_r15_animgraph", check_people_r15_and_animgraph),
        ("night_lighting_and_curb_parking", check_night_lighting_and_curb_parking),
    ]
    for name, fn in checks:
        errs = fn()
        if errs:
            print(f"[FAIL] {name}:")
            for e in errs:
                print(f"  - {e}")
            all_errors.extend(errs)
        else:
            print(f"[PASS] {name}")

    if all_errors:
        print(f"FAIL: {len(all_errors)} issue(s)")
        return 1
    print("OK: all lane life system checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
