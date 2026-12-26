#!/usr/bin/env py -3
"""Automated static & artifact verification for lane life vehicles & assets.

Checks:
  1. All 9 Korean vehicles exist in assets/blender/life/exports/manifest.json.
  2. Every LOD0 and LOD1 .glb file exists, is non-empty, matches SHA-256, and obeys
     instance budgets (LOD0 <= 6 instances, LOD1 == 1 instance).
  3. Scale renders beside 1.70 m person exist (core + extra).
  4. Vehicles.luau enforces strict 1:1 class-to-template mapping (no cross-class fallback
     like compact -> Car_Porter) and exposes parkedVehicle(kind, colorSeed, cf).
"""

from __future__ import annotations

import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "assets" / "blender" / "life" / "exports" / "manifest.json"
VEHICLES_LUAU = ROOT / "src" / "shared" / "Build" / "Streetscape" / "Vehicles.luau"

EXPECTED_KINDS = {
    "compact": "Car_Compact",
    "sedan": "Car_Sedan",
    "suv": "Car_SUV",
    "van": "Car_Van",
    "porter": "Car_Porter",
    "compact_box": "Car_CompactBox",
    "crossover": "Car_Crossover",
    "shuttle": "Car_Shuttle",
    "cargo_box": "Car_CargoBox",
}


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    errors: list[str] = []

    if not MANIFEST.exists():
        errors.append(f"missing manifest: {MANIFEST}")
    else:
        data = json.loads(MANIFEST.read_text(encoding="utf-8"))
        by_kind = {row["kind"]: row for row in data}
        for kind in EXPECTED_KINDS:
            row = by_kind.get(kind)
            if not row:
                errors.append(f"manifest missing vehicle kind: {kind}")
                continue
            if row["lod0_instances"] > 6:
                errors.append(f"{kind}: lod0_instances={row['lod0_instances']} > 6")
            if row["lod1_instances"] != 1:
                errors.append(f"{kind}: lod1_instances={row['lod1_instances']} != 1")
            for key in ("lod0", "lod1"):
                rel = Path(row[f"{key}_file"].replace("\\", "/"))
                full = ROOT / rel
                if not full.exists():
                    errors.append(f"{kind} {key}: missing file {full}")
                    continue
                if full.stat().st_size < 1000:
                    errors.append(f"{kind} {key}: file too small ({full.stat().st_size} B)")
                actual = sha256(full)
                if actual != row[f"{key}_sha256"]:
                    errors.append(f"{kind} {key}: sha256 mismatch")

    for render_name in ("lineup_core_with_170cm.png", "lineup_extra_with_170cm.png"):
        rp = ROOT / "assets" / "blender" / "life" / "renders" / render_name
        if not rp.exists() or rp.stat().st_size < 5000:
            errors.append(f"missing/invalid scale render: {rp}")

    src = VEHICLES_LUAU.read_text(encoding="utf-8")
    if "function Vehicles.parkedVehicle(" not in src:
        errors.append("Vehicles.luau missing Vehicles.parkedVehicle API")
    if "function Vehicles.templateNameFor(" not in src:
        errors.append("Vehicles.luau missing Vehicles.templateNameFor")
    # Ensure each kind block maps strictly to its own templateLod0
    for kind, tmpl in EXPECTED_KINDS.items():
        pat = rf"{kind}\s*=\s*\{{[^}}]*templateLod0\s*=\s*\"{tmpl}\""
        if not re.search(pat, src, re.DOTALL):
            errors.append(f"Vehicles.luau: {kind} does not map strictly to {tmpl}")
    # Regression guard: compact must NEVER reference Car_Porter or Car_SUV
    compact_match = re.search(r"compact\s*=\s*\{[^}]*\}", src, re.DOTALL)
    if compact_match and ("Car_Porter" in compact_match.group(0) or "Car_SUV" in compact_match.group(0)):
        errors.append("Vehicles.luau regression: compact references Car_Porter or Car_SUV")

    # F1 checks: 10 Korean vehicle kinds (incl. taxi), RimSpin specs for all 10, per-kind Tuning,
    # confirmed horn H + server/client bridge, HUD instant clock sync, and pedestrian car/horn reactions.
    all_kinds = list(EXPECTED_KINDS.keys()) + ["taxi"]
    if 'taxi =' not in src or 'templateLod0 = "Car_Taxi"' not in src:
        errors.append("Vehicles.luau missing taxi kind definition")
    for fn_tok in ("function Vehicles.meshTemplateFor(", "function Vehicles.attachVariantTrim(", "function Vehicles.hasMesh("):
        if fn_tok not in src:
            errors.append(f"Vehicles.luau missing F1 helper: {fn_tok}")

    rims_src = (ROOT / "src" / "shared" / "Drive" / "Rims.luau").read_text(encoding="utf-8")
    for kind in all_kinds:
        if not re.search(rf"\b{kind}\s*=\s*\{{", rims_src):
            errors.append(f"Rims.luau missing SPECS entry for {kind}")

    tuning_src = (ROOT / "src" / "shared" / "Drive" / "Tuning.luau").read_text(encoding="utf-8")
    for tok in ("forKind", "labelFor", "KIND_LABELS"):
        if tok not in tuning_src:
            errors.append(f"Tuning.luau missing {tok}")

    horn_sig = ROOT / "src" / "shared" / "Drive" / "HornSignal.luau"
    if not horn_sig.exists():
        errors.append("missing src/shared/Drive/HornSignal.luau")
    else:
        hs_src = horn_sig.read_text(encoding="utf-8")
        for tok in ("REMOTE_NAME", "emitClientHorn", "onClientHorn"):
            if tok not in hs_src:
                errors.append(f"HornSignal.luau missing {tok}")

    drive_client_src = (ROOT / "src" / "client" / "DriveClient.luau").read_text(encoding="utf-8")
    for tok in ("function DriveClient.honk()", "Enum.KeyCode.H", "GetFocusedTextBox", "HornSignal.emitClientHorn", "HornButton"):
        if tok not in drive_client_src:
            errors.append(f"DriveClient.luau missing horn token: {tok}")

    drive_service_src = (ROOT / "src" / "server" / "World" / "DriveService.luau").read_text(encoding="utf-8")
    for tok in ("ensureCurbParked", "HornSignal.REMOTE_NAME", "Tuning.labelFor", "FireAllClients"):
        if tok not in drive_service_src:
            errors.append(f"DriveService.luau missing F1 token: {tok}")

    traffic_src = (ROOT / "src" / "shared" / "Traffic.luau").read_text(encoding="utf-8")
    for tok in ('kind = "taxi"', "Vehicles.meshTemplateFor(", "Vehicles.attachVariantTrim(", "function Traffic.writeHazards("):
        if tok not in traffic_src:
            errors.append(f"Traffic.luau missing F1 token: {tok}")

    hud_src = (ROOT / "src" / "client" / "Hud" / "Hud.luau").read_text(encoding="utf-8")
    if "task.wait(5)" in hud_src:
        errors.append("Hud.luau still polls clock with 5s lag (task.wait(5))")
    for tok in ('GetPropertyChangedSignal("ClockTime")', 'GetAttributeChangedSignal("ClockOverride")', 'GetAttributeChangedSignal("TimePreset")'):
        if tok not in hud_src:
            errors.append(f"Hud.luau missing instant clock signal: {tok}")

    crowd_src = (ROOT / "src" / "client" / "People" / "Crowd.luau").read_text(encoding="utf-8")
    for tok in ('"yield_car"', "collectVehicleHazards", "evaluateVehicleHazard", "Traffic.writeHazards", "HornSignal.onClientHorn", "function Crowd.triggerHornAt("):
        if tok not in crowd_src:
            errors.append(f"Crowd.luau missing car/horn reaction token: {tok}")

    if errors:
        for e in errors:
            print(f"[FAIL] {e}")
        return 1
    print(f"[PASS] {len(EXPECTED_KINDS)} Blender GLB vehicles + F1 (10 kinds, RimSpin, horn H, HUD clock sync, pedestrian car/horn reactions) verified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
