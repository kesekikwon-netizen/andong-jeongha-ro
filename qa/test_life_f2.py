#!/usr/bin/env py -3
"""Automated static verification suite for BACKLOG F2:
  1. Rain and wet road (`src/client/Weather/RainWeather.luau`, `src/shared/Nature/SeasonVFX.luau`)
  2. Sound by place (`src/client/Audio/PlaceZones.luau`, `src/client/Audio/Soundscape.luau`, `init.luau`)
  3. Small street motion (`src/shared/Nature/FoliageWind.luau`, `src/client/StreetMotion.luau`)
  4. Client wiring (`src/client/init.client.luau`) and strict Audio API / provenance compliance.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

F2_LUAU_FILES = [
    "src/client/Audio/PlaceZones.luau",
    "src/client/Audio/Soundscape.luau",
    "src/client/Audio/init.luau",
    "src/client/Weather/RainWeather.luau",
    "src/client/StreetMotion.luau",
    "src/shared/Nature/FoliageWind.luau",
    "src/shared/Nature/SeasonVFX.luau",
    "src/client/init.client.luau",
]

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

VERIFIED_AUDIO_IDS = {
    "9112854440",  # rainLoop (55.9s)
    "9112793880",  # rainHeavy (51.0s)
    "9116258071",  # windLeaves (75.8s)
    "9116970949",  # birdsMorning (75.2s)
    "9112762653",  # cricketsVFX (56.0s)
    "9112758136",  # marketVFX (63.2s)
    "9117064941",  # streetQuiet (115.5s)
    "9112765439",  # nightCrickets (51.0s)
    "9112771906",  # farTraffic (27.0s)
    "9112889082",  # wireHum (36.0s)
    "9119081659",  # shopDoorBell (4.4s)
    "9125491820",  # shopDoorChime (4.9s)
    "9118780128",  # schoolBell (32.8s)
    "9114295858",  # schoolKids (45.2s)
}


def main() -> int:
    errors: list[str] = []

    # 1. Strict headers + no banned audio IDs + no .CollisionFidelity writes
    for rel in F2_LUAU_FILES:
        path = ROOT / rel
        if not path.exists():
            errors.append(f"missing F2 file: {rel}")
            continue
        text = path.read_text(encoding="utf-8")
        first = text.splitlines()[0].strip() if text else ""
        if first != "--!strict":
            errors.append(f"{rel}: missing --!strict header")
        if ".CollisionFidelity" in text:
            errors.append(f"{rel}: forbidden runtime .CollisionFidelity write")
        for bad in BANNED_AUDIO_IDS:
            if bad in text:
                errors.append(f"{rel}: contains banned audio id {bad}")
        for m in re.finditer(r"rbxassetid://(\d+)", text):
            aid = m.group(1)
            if aid not in VERIFIED_AUDIO_IDS:
                errors.append(f"{rel}: unverified audio asset id rbxassetid://{aid}")

    # 2. Rain & wet road checks
    rain = (ROOT / "src/client/Weather/RainWeather.luau").read_text(encoding="utf-8")
    for tok in (
        "WeatherPreset",
        "WeatherOverride",
        "RainStreaks",
        "GroundSplashes",
        "WetPuddles",
        "RoRainColorCorrection",
        "restoreAllWetSurfaces",
        "p.Color = orig.color",
        "p.Reflectance = orig.reflectance",
        "p.Material = orig.material",
        "p.MaterialVariant = orig.materialVariant",
        "cachedPreset",
        "function RainWeather.stats()",
        "function RainWeather.stop()",
    ):
        if tok not in rain:
            errors.append(f"RainWeather.luau missing required token: {tok}")

    # 3. Sound by place checks (modern Audio API only, 5 zones + rain)
    zones = (ROOT / "src/client/Audio/PlaceZones.luau").read_text(encoding="utf-8")
    for z in ('"school"', '"commercial"', '"apartment"', '"park"', '"perimeter"'):
        if z not in zones:
            errors.append(f"PlaceZones.luau missing zone {z}")
    if "function PlaceZones.sample(" not in zones:
        errors.append("PlaceZones.luau missing PlaceZones.sample")

    soundscape = (ROOT / "src/client/Audio/Soundscape.luau").read_text(encoding="utf-8")
    if 'Instance.new("Sound")' in soundscape or 'Instance.new("SoundGroup")' in soundscape:
        errors.append("Soundscape.luau must use Audio API, not legacy Sound/SoundGroup")
    for tok in (
        "PlaceZones.sample",
        "RoAudioZone",
        "CommercialHum",
        "PerimeterTraffic",
        "SpringRain",
        "WeatherPreset",
        "function Soundscape.currentZone()",
        "function Soundscape.stats()",
    ):
        if tok not in soundscape:
            errors.append(f"Soundscape.luau missing F2 token: {tok}")

    season_vfx = (ROOT / "src/shared/Nature/SeasonVFX.luau").read_text(encoding="utf-8")
    if 'Instance.new("Sound")' in season_vfx:
        errors.append("SeasonVFX.luau still spawns duplicate legacy Sound objects")
    for tok in ("WeatherPreset", "WeatherOverride", "MayLeafDrift", "MayGreenLeaves", "function SeasonVFX.stats()"):
        if tok not in season_vfx:
            errors.append(f"SeasonVFX.luau missing F2 token: {tok}")

    # 4. Street motion & FoliageWind checks (55m cull, BulkMoveTo, restore on stop)
    motion = (ROOT / "src/client/StreetMotion.luau").read_text(encoding="utf-8")
    for tok in (
        "--!native",
        "ACTIVE_RADIUS_M = 55",
        "LandmarkBlade",
        "AwningValance",
        "BalconyLaundry_",
        "RoofRailing",
        "BalconySafetyRail",
        "BulkMoveTo",
        "e.part.CFrame = e.origin",
        "function StreetMotion.stats()",
        "function StreetMotion.stop()",
    ):
        if tok not in motion:
            errors.append(f"StreetMotion.luau missing F2 token: {tok}")

    wind = (ROOT / "src/shared/Nature/FoliageWind.luau").read_text(encoding="utf-8")
    for tok in ("--!native", "WeatherPreset", "scanDistrictFoliage", "Gangnam1WestTree", '"trunk"', "function FoliageWind.stats()", "part.CFrame = e.origin"):
        if tok not in wind:
            errors.append(f"FoliageWind.luau missing F2 token: {tok}")

    # 5. Client init wiring
    client_init = (ROOT / "src/client/init.client.luau").read_text(encoding="utf-8")
    for tok in ("RainWeather.start", "StreetMotion.start"):
        if tok not in client_init:
            errors.append(f"src/client/init.client.luau missing wiring: {tok}")

    if errors:
        for e in errors:
            print(f"[FAIL] {e}")
        return 1
    print("[PASS] F2 verified (rain + reversible wet road/puddles, 5-zone Audio API soundscape, 55m-culled leaves/signs/laundry motion, client wiring)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
