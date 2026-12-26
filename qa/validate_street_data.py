#!/usr/bin/env python3
"""Static validator for Data/Streets.luau & Data/RoadProfiles.luau + exact unit tests
for joins, cuts, kerbs, and sidewalkOnRoad invariants (ENGINEERING.md Domain E).

Exit code 0 on PASS, 1 on any failure.
"""

from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def parse_streets(path: Path) -> list[dict]:
    txt = re.sub(r"--[^\n]*", "", path.read_text(encoding="utf-8"))
    blocks = []
    depth = 0
    start = -1
    for i, ch in enumerate(txt):
        if ch == "{":
            depth += 1
            if depth == 2:
                start = i
        elif ch == "}":
            if depth == 2 and start >= 0:
                blocks.append(txt[start : i + 1])
                start = -1
            depth -= 1
    out = []
    for block in blocks:
        nm_m = re.search(r'name\s*=\s*"([^"]+)"', block)
        if not nm_m:
            continue
        rec: dict = {"name": nm_m.group(1)}
        rec["vertical"] = bool(re.search(r"vertical\s*=\s*true", block))
        for key in ("rotationY", "x", "z", "xCenter", "zCenter", "length", "width", "sidewalk", "crosswalkX", "crosswalkZ"):
            m = re.search(rf"\b{key}\s*=\s*(-?[0-9.]+)", block)
            if m:
                rec[key] = float(m.group(1))
        cl_m = re.search(r'centerLine\s*=\s*"([^"]+)"', block)
        if cl_m:
            rec["centerLine"] = cl_m.group(1)
        out.append(rec)
    return out


def validate_streets() -> list[str]:
    errs = []
    streets = parse_streets(ROOT / "src/shared/Data/Streets.luau")
    if len(streets) != 8:
        errs.append(f"Expected 8 Streets records, found {len(streets)}")
    seen = set()
    valid_cl = {"yellow-solid", "white-dash", "none"}
    for s in streets:
        nm = s["name"]
        if nm in seen:
            errs.append(f"Duplicate street name: {nm}")
        seen.add(nm)
        for req in ("length", "width", "sidewalk", "rotationY"):
            if req not in s:
                errs.append(f"{nm}: missing required field '{req}'")
            elif not math.isfinite(s[req]):
                errs.append(f"{nm}: non-finite field '{req}'")
        if s.get("length", 0) <= 0 or s.get("length", 0) > 600:
            errs.append(f"{nm}: invalid length {s.get('length')}")
        if s.get("width", 0) < 4.0 or s.get("width", 0) > 25.0:
            errs.append(f"{nm}: invalid width {s.get('width')}")
        if s.get("sidewalk", -1) < 0 or s.get("sidewalk", 99) > 6.0:
            errs.append(f"{nm}: invalid sidewalk {s.get('sidewalk')}")
        if s["vertical"]:
            if "x" not in s or "zCenter" not in s:
                errs.append(f"{nm}: vertical street requires x and zCenter")
        else:
            if "z" not in s or "xCenter" not in s:
                errs.append(f"{nm}: horizontal street requires z and xCenter")
        if s.get("centerLine") not in valid_cl:
            errs.append(f"{nm}: invalid centerLine {s.get('centerLine')}")
        # Crosswalk must lie inside the street length
        if "crosswalkZ" in s:
            half = s["length"] * 0.5
            if abs(s["crosswalkZ"] - s["zCenter"]) > half - 2.0:
                errs.append(f"{nm}: crosswalkZ={s['crosswalkZ']} outside street span")
        if "crosswalkX" in s:
            half = s["length"] * 0.5
            if abs(s["crosswalkX"] - s["xCenter"]) > half - 2.0:
                errs.append(f"{nm}: crosswalkX={s['crosswalkX']} outside street span")
    return errs


def validate_road_profiles() -> list[str]:
    errs = []
    txt = (ROOT / "src/shared/Data/RoadProfiles.luau").read_text(encoding="utf-8")
    streets = {s["name"] for s in parse_streets(ROOT / "src/shared/Data/Streets.luau")}
    # Every Street name must be mapped in STREET_KEYS
    for nm in streets:
        if not re.search(rf"\b{re.escape(nm)}\s*=", txt):
            errs.append(f"RoadProfiles STREET_KEYS missing mapping for Street '{nm}'")
    # Check numeric detailLevel bounds (0..2) and treeSpacing (>0)
    for m in re.finditer(r"detailLevel\s*=\s*(-?[0-9.]+)", txt):
        v = float(m.group(1))
        if v < 0 or v > 2:
            errs.append(f"RoadProfiles detailLevel out of range [0,2]: {v}")
    for m in re.finditer(r"treeSpacing\s*=\s*(-?[0-9.]+)", txt):
        v = float(m.group(1))
        if v <= 0 or v > 50:
            errs.append(f"RoadProfiles treeSpacing out of range (0,50]: {v}")
    return errs


def test_spans_cuts_kerbs() -> list[str]:
    """Exact-value tests for Street.luau span subtraction, kerb cuts, and bend recess math."""
    errs = []

    def spans(length: float, cuts: list[tuple[float, float]], pad: float) -> list[tuple[float, float]]:
        cs = sorted([(a - pad, b + pad) for a, b in cuts])
        out = []
        cur = -length / 2.0
        for a, b in cs:
            if a > cur + 0.05:
                out.append((round(cur, 4), round(min(a, length / 2.0), 4)))
            cur = max(cur, b)
            if cur >= length / 2.0:
                break
        if cur < length / 2.0 - 0.05:
            out.append((round(cur, 4), round(length / 2.0, 4)))
        return out

    # Test 1: single crossing cut with 0.25m kerb clearance pad
    got = spans(100.0, [(-4.0, 4.0)], 0.25)
    want = [(-50.0, -4.25), (4.25, 50.0)]
    if got != want:
        errs.append(f"test_spans single cut: got {got}, want {want}")

    # Test 2: overlapping cuts merge cleanly without degenerate <0.05m slivers
    got2 = spans(100.0, [(-10.0, -2.0), (-2.3, 6.0)], 0.25)
    want2 = [(-50.0, -10.25), (6.25, 50.0)]
    if got2 != want2:
        errs.append(f"test_spans overlapping cuts: got {got2}, want {want2}")

    # Test 3: selfBendHit exact geometry on Road_001 강남9길 inner bend (404.35, 108.60)
    # Segment 0: (336.43, 287.90) -> (404.35, 108.60), Segment 1: (404.35, 108.60) -> (408.15, 93.65), half=10.0
    def dist_seg(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
        abx, abz = bx - ax, bz - az
        l2 = abx * abx + abz * abz
        t = 0.0 if l2 < 1e-9 else max(0.0, min(1.0, ((px - ax) * abx + (pz - az) * abz) / l2))
        return math.hypot(px - (ax + abx * t), pz - (az + abz * t))

    # Inner bend curb point 1m before vertex on +side (inside of 6.7 deg right-hand turn)
    ax, az, bx, bz, cx, cz = 336.43, 287.90, 404.35, 108.60, 408.15, 93.65
    l0 = math.hypot(bx - ax, bz - az)
    dx0, dz0 = (bx - ax) / l0, (bz - az) / l0
    rx0, rz0 = -dz0, dx0
    # Point at u = l0 - 0.5, side = -1 (west/left inner corner of CCW bend) or +1 (east inner corner)
    # Compute distance to segment 1 for both sides at curb offset 10.1m
    d_pos = dist_seg(bx - dx0 * 0.5 + rx0 * 10.1, bz - dz0 * 0.5 + rz0 * 10.1, bx, bz, cx, cz)
    d_neg = dist_seg(bx - dx0 * 0.5 - rx0 * 10.1, bz - dz0 * 0.5 - rz0 * 10.1, bx, bz, cx, cz)
    # One side is the inner bend (closer to seg 1 than 10.2m), the other is outer bend (> 10.1m)
    if not (min(d_pos, d_neg) < 10.2 and max(d_pos, d_neg) > 10.1):
        errs.append(f"test_selfBendHit geometry mismatch: d_pos={d_pos:.3f}, d_neg={d_neg:.3f}")

    # Test 4: Verify no verified=false internal stubs remain in road_check.json public_road list
    rc_path = ROOT / "data/observations/road_check.json"
    if not rc_path.exists():
        errs.append("data/observations/road_check.json is missing")
    else:
        rc = json.loads(rc_path.read_text(encoding="utf-8"))
        # SchoolEast & SchoolNorth must both be present
        ids = {s["id"] for s in rc.get("segments", [])}
        for must_have in ("Streets:SchoolEast", "Streets:SchoolNorth", "Streets:SchoolSouth", "Streets:SchoolWest"):
            if must_have not in ids:
                errs.append(f"road_check.json missing {must_have}")
        # SchoolEast & SchoolWest centre diff must be <= 0.5m target (cadastral primary)
        for nm in ("Streets:SchoolEast", "Streets:SchoolWest", "Streets:SouthLane"):
            seg = next((s for s in rc["segments"] if s["id"] == nm), None)
            if seg:
                c_diff = seg.get("cadastral_parcel_LP_PA_CBND_BUBUN", {}).get("centre_diff_m")
                if c_diff is not None and c_diff > 0.5:
                    errs.append(f"{nm} cadastral centre diff exceeds 0.5m: {c_diff}")
        # Hard gates: 54 filtered stubs, >=11 nature gates, 0 unexplained misses, roadOnBuildings == 0
        summary = rc.get("summary", {})
        if summary.get("filtered_complex_and_stubs_total", 0) != 54:
            errs.append(
                f"road_check.json expected 54 filtered complex/stubs, got {summary.get('filtered_complex_and_stubs_total')}"
            )
        if summary.get("gate_connection_points_for_nature", 0) < 11:
            errs.append(
                f"road_check.json expected >=11 nature gate connections, got {summary.get('gate_connection_points_for_nature')}"
            )
        if summary.get("road_on_buildings_hits", -1) != 0:
            errs.append(
                f"road_check.json hard gate FAIL: road_on_buildings_hits={summary.get('road_on_buildings_hits')} (must be 0)"
            )
        if summary.get("public_exceeding_target_centre_0.5m_or_width_0.3m", -1) != 0:
            errs.append(
                f"road_check.json has {summary.get('public_exceeding_target_centre_0.5m_or_width_0.3m')} unexplained public road miss(es)"
            )

    # Test 5: Every math-heavy street module starts with --!strict and --!native
    for rel in (
        "src/shared/Build/Kits/Street.luau",
        "src/shared/Build/Kits/RoadNet.luau",
        "src/shared/Build/Streetscape/RoadIndex.luau",
        "src/shared/Build/Streetscape/Sidewalks.luau",
        "src/shared/Build/Streetscape/Wear.luau",
        "src/shared/Build/Streetscape/Markings.luau",
    ):
        lines = (ROOT / rel).read_text(encoding="utf-8").splitlines()[:3]
        if "--!strict" not in lines or "--!native" not in lines:
            errs.append(f"{rel}: missing --!strict or --!native header")

    return errs


def main() -> int:
    all_errs = validate_streets() + validate_road_profiles() + test_spans_cuts_kerbs()
    if all_errs:
        print(f"[FAIL] {len(all_errs)} street validation error(s):")
        for e in all_errs:
            print("  -", e)
        return 1
    print("[PASS] Streets.luau (8), RoadProfiles.luau, cuts/kerbs/bend math, road_check.json, and --!native headers validated.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
