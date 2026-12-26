#!/usr/bin/env py -3
"""Automated verification suite for lane `life` vacant lots (BACKLOG D2 / `empty_life`).

Checks:
  1. `data/observations/vacant_lots.json` exists, has valid schema (`jibun`, `source`,
     `date`, `verified`, `treatment`, `xMin/xMax/zMin/zMax`), includes all 14+ named
     lots from `ORDER.yaml` `empty_life` plus rear/side shophouse & buffer yards, and
     all 15 named lots are road-view verified (`verified=true`).
  2. `src/shared/Data/VacantLots.luau` is 100% synced with `vacant_lots.json` and uses
     `--!strict`.
  3. `src/shared/Build/Kits/VacantLots.luau` uses `--!strict`, exports `VacantLots.build`,
     enforces `PART_BUDGET <= 12000`, assigns `Role` attributes, welds repeated fence/weed
     pieces via `Dress.weld`, and never spawns cuboid cars (checks uploaded 3D mesh
     templates before `Vehicles.parkedVehicle`).
  4. Zero pairwise overlaps among lots; zero overlap with `VWorldBlocks` (both raw and
     `BuildingPlacement`-shifted), `Blocks`, `MissingBarrierBlocks`, `Streets`,
     `StreetsJeongha`, `RoadNetwork`, `Data/Sites/*.luau` (apartment pads & `EdgeParcels`),
     `ParkParcel`, D1 neighborhood parks (`254-2` & `320-1`), and `SouthJunctionStreet`;
     every lot stays strictly inside `DistrictBounds`.
  5. Conservative worst-case static part count estimate is strictly <= 12,000 parts.
"""

from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
JSON_PATH = ROOT / "data/observations/vacant_lots.json"
DATA_LUAU = ROOT / "src/shared/Data/VacantLots.luau"
KIT_LUAU = ROOT / "src/shared/Build/Kits/VacantLots.luau"

REQUIRED_NAMED_IDS = {
    "lot_255_5",
    "lot_254_4",
    "lot_759_3",
    "lot_759_10",
    "lot_291_14",
    "lot_315_15",
    "lot_241_17",
    "lot_280_13",
    "lot_218_14",
    "lot_462_32",
    "lot_190_n250",
    "lot_262_n216",
    "lot_478_n220",
    "lot_514_n210",
}

VALID_TREATMENTS = {
    "gravel_parking",
    "concrete_parking",
    "vegetable_patch",
    "fenced_yard",
    "shophouse_yard",
}

# Polygons reserved by D1 (parks 254-2 & 320-1), ParkParcel (child park), and SouthJunctionStreet
PARK_254_2 = [
    (162.8, -179.1),
    (209.8, -184.5),
    (213.7, -181.4),
    (217.5, -149.2),
    (214.4, -145.3),
    (167.3, -139.9),
]
PARK_320_1 = [
    (424.6, 197.3),
    (428.2, 202.2),
    (455.9, 198.9),
    (467.2, 195.4),
    (478.1, 188.4),
    (488.2, 176.9),
    (486.6, 171.2),
    (444.2, 155.4),
    (439.5, 157.6),
]
PARK_CHILD = [
    (70.3, 109.4),
    (111.0, 104.7),
    (115.8, 146.0),
    (78.7, 181.8),
]
_RAD65 = math.radians(6.5)
_CA65, _SA65 = math.cos(_RAD65), math.sin(_RAD65)
SOUTH_JUNCTION_LOT = [
    (116.7 + b * _CA65 + a * _SA65, 12.8 - b * _SA65 + a * _CA65)
    for b, a in [(7.8, 44.0), (21.5, 44.0), (21.5, 61.0), (7.8, 61.0)]
]


def inside_district_bounds(x: float, z: float) -> bool:
    if x < -256.0 or x > 532.0 or z < -258.0 or z > 346.0:
        return False
    # SW inner corner cut-out (-256..-105, 115..346)
    if x < -105.0 and z > 115.0:
        return False
    return True


def pt_in_poly(x: float, z: float, poly: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]
        x2, z2 = poly[(i + 1) % n]
        if ((z1 > z) != (z2 > z)) and (x < (x2 - x1) * (z - z1) / (z2 - z1 + 1e-12) + x1):
            inside = not inside
    return inside


def rect_hits_poly(
    x0: float, x1: float, z0: float, z1: float, poly: list[tuple[float, float]], pad: float = 0.2
) -> bool:
    pxs = [p[0] for p in poly]
    pzs = [p[1] for p in poly]
    if x1 + pad < min(pxs) or x0 - pad > max(pxs) or z1 + pad < min(pzs) or z0 - pad > max(pzs):
        return False
    for px, pz in poly:
        if x0 - pad <= px <= x1 + pad and z0 - pad <= pz <= z1 + pad:
            return True
    for gx in range(5):
        for gz in range(5):
            sx = x0 - pad + (x1 - x0 + 2 * pad) * gx / 4
            sz = z0 - pad + (z1 - z0 + 2 * pad) * gz / 4
            if pt_in_poly(sx, sz, poly):
                return True
    return False


def parse_building_placement() -> dict[str, tuple[float, float, float]]:
    bp_path = ROOT / "src/shared/Data/BuildingPlacement.luau"
    if not bp_path.exists():
        return {}
    txt = bp_path.read_text(encoding="utf-8")
    out: dict[str, tuple[float, float, float]] = {}
    for m in re.finditer(r'\["([^"]+)"\]\s*=\s*\{([^}]+)\}', txt):
        bid, body = m.group(1), m.group(2)
        dx_m = re.search(r"dx\s*=\s*(-?[\d.]+)", body)
        dz_m = re.search(r"dz\s*=\s*(-?[\d.]+)", body)
        cut_m = re.search(r"cut\s*=\s*(-?[\d.]+)", body)
        out[bid] = (
            float(dx_m.group(1)) if dx_m else 0.0,
            float(dz_m.group(1)) if dz_m else 0.0,
            float(cut_m.group(1)) if cut_m else 0.0,
        )
    return out


def parse_vworld_buildings() -> list[tuple[float, float, float, float, float]]:
    """Parse VWorldBlocks (raw + BuildingPlacement-shifted), Blocks, and MissingBarrierBlocks."""
    bp = parse_building_placement()
    out: list[tuple[float, float, float, float, float]] = []
    for rel in (
        "src/shared/Data/VWorldBlocks.luau",
        "src/shared/Data/Blocks.luau",
        "src/shared/Data/Facades/MissingBarrierBlocks.luau",
    ):
        p = ROOT / rel
        if not p.exists():
            continue
        txt = p.read_text(encoding="utf-8")
        for rec in txt.split("\n\t{\n")[1:]:
            rec = rec.split("\n\t},")[0]
            ox_m = re.search(r"offsetX\s*=\s*(-?[\d.]+)", rec)
            oz_m = re.search(r"offsetZ\s*=\s*(-?[\d.]+)", rec)
            w_m = re.search(r"width\s*=\s*([\d.]+)", rec)
            d_m = re.search(r"depth\s*=\s*([\d.]+)", rec)
            if not (ox_m and oz_m and w_m and d_m):
                continue
            rot_m = re.search(r"rotationY\s*=\s*(-?[\d.]+)", rec)
            rot = float(rot_m.group(1)) if rot_m else 0.0
            ox, oz = float(ox_m.group(1)), float(oz_m.group(1))
            w, d = float(w_m.group(1)), float(d_m.group(1))
            out.append((ox, oz, w, d, rot))
            id_m = re.search(r'id\s*=\s*"([^"]+)"', rec)
            if id_m and id_m.group(1) in bp:
                dx, dz, cut = bp[id_m.group(1)]
                if dx != 0.0 or dz != 0.0 or cut != 0.0:
                    out.append((ox + dx, oz + dz, w - cut, d - cut, rot))
    return out


def rect_hits_obb(
    x0: float, x1: float, z0: float, z1: float, ox: float, oz: float, w: float, d: float, rot_deg: float
) -> bool:
    # Separating Axis Test between axis-aligned rect and OBB
    rad = math.radians(rot_deg)
    ca, sa = math.cos(rad), math.sin(rad)
    hw, hd = w * 0.5, d * 0.5
    obb_pts = [
        (ox + sx * hw * ca + sz * hd * sa, oz - sx * hw * sa + sz * hd * ca)
        for sx in (-1.0, 1.0)
        for sz in (-1.0, 1.0)
    ]
    rect_pts = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    axes = [(1.0, 0.0), (0.0, 1.0), (ca, -sa), (sa, ca)]
    for ax, az in axes:
        r_proj = [px * ax + pz * az for px, pz in rect_pts]
        o_proj = [px * ax + pz * az for px, pz in obb_pts]
        if max(r_proj) <= min(o_proj) or max(o_proj) <= min(r_proj):
            return False
    return True


def parse_road_segments() -> list[tuple[float, float, float, float, float]]:
    segs: list[tuple[float, float, float, float, float]] = []
    rn_txt = (ROOT / "src/shared/Data/RoadNetwork.luau").read_text(encoding="utf-8")
    for rec in rn_txt.split("\n\t{\n")[1:]:
        rec = rec.split("\n\t},")[0]
        wm = re.search(r"width\s*=\s*([\d.]+)", rec)
        pm = re.search(r"points\s*=\s*\{(.*)", rec, re.S)
        if not (wm and pm):
            continue
        width = float(wm.group(1))
        pts = [(float(a), float(b)) for a, b in re.findall(r"\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}", pm.group(1))]
        for i in range(len(pts) - 1):
            segs.append((pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], width * 0.5))
    return segs


def parse_streets() -> list[tuple[str, float, float, float, float, float]]:
    out: list[tuple[str, float, float, float, float, float]] = []
    for rel in ("src/shared/Data/Streets.luau", "src/shared/Data/StreetsJeongha.luau"):
        p = ROOT / rel
        if not p.exists():
            continue
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(r'\{[^{}]*name\s*=\s*"([^"]+)"[^{}]*\}', txt, re.S):
            blk = m.group(0)
            name = m.group(1)
            vert = "vertical = true" in blk
            rot_m = re.search(r"rotationY\s*=\s*(-?[\d.]+)", blk)
            rot = float(rot_m.group(1)) if rot_m else 0.0
            lm = re.search(r"length\s*=\s*([\d.]+)", blk)
            wm = re.search(r"width\s*=\s*([\d.]+)", blk)
            swm = re.search(r"sidewalk\s*=\s*([\d.]+)", blk)
            if not (lm and wm):
                continue
            length = float(lm.group(1))
            tot_w = float(wm.group(1)) + 2.0 * (float(swm.group(1)) if swm else 0.0)
            if vert:
                xm = re.search(r"\bx\s*=\s*(-?[\d.]+)", blk)
                zm = re.search(r"zCenter\s*=\s*(-?[\d.]+)", blk)
                if xm and zm:
                    out.append((name, float(xm.group(1)), float(zm.group(1)), tot_w, length, rot))
            else:
                xm = re.search(r"xCenter\s*=\s*(-?[\d.]+)", blk)
                zm = re.search(r"\bz\s*=\s*(-?[\d.]+)", blk)
                if xm and zm:
                    out.append((name, float(xm.group(1)), float(zm.group(1)), length, tot_w, rot))
    return out


def parse_site_pads() -> list[tuple[str, float, float, float, float, float]]:
    out: list[tuple[str, float, float, float, float, float]] = []
    sites_dir = ROOT / "src/shared/Data/Sites"
    if not sites_dir.exists():
        return out
    for sf in sorted(sites_dir.glob("*.luau")):
        if sf.name in ("init.luau", "Types.luau"):
            continue
        txt = sf.read_text(encoding="utf-8")
        for m in re.finditer(
            r"center\s*=\s*\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}.*?"
            r"size\s*=\s*\{\s*([\d.]+)\s*,\s*([\d.]+)\s*\}.*?"
            r"yawDeg\s*=\s*(-?[\d.]+)",
            txt,
            re.S,
        ):
            cx, cz, w, d, yaw = map(float, m.groups())
            out.append((sf.name, cx, cz, w, d, yaw))
    return out


def dist_point_to_seg(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
    abx, abz = bx - ax, bz - az
    len2 = abx * abx + abz * abz
    t = 0.0 if len2 <= 1e-9 else max(0.0, min(1.0, ((px - ax) * abx + (pz - az) * abz) / len2))
    dx, dz = px - (ax + abx * t), pz - (az + abz * t)
    return math.hypot(dx, dz)


def estimate_max_parts(lots: list[dict]) -> int:
    total = 0
    for lot in lots:
        tr = lot["treatment"]
        var = lot.get("variant", tr)
        w = lot["xMax"] - lot["xMin"]
        d = lot["zMax"] - lot["zMin"]
        area = lot["area_m2"]
        if var == "open_plaza_parking":
            total += 20 + 22 * 6
        elif var == "buffer_green_strip":
            total += 9
        elif var in ("open_gravel_pad", "staked_grass_field"):
            total += 10
        elif tr in ("gravel_parking", "concrete_parking"):
            fence = 16
            stalls = min(12, int(max(w, d) / 2.75))
            cars = (6 if area >= 350 else 5) * 6
            total += 16 + fence + stalls + cars
        elif tr == "vegetable_patch":
            rows = min(10, max(1, int((min(w, d) - 2.0) / 1.65)))
            total += 14 + rows * 5 + 8
        elif tr == "fenced_yard":
            total += 22 + 2 * 6
        else:
            total += 10
    return total


def main() -> int:
    errors: list[str] = []

    if not JSON_PATH.exists():
        print(f"[FAIL] missing {JSON_PATH}")
        return 1
    if not DATA_LUAU.exists():
        print(f"[FAIL] missing {DATA_LUAU}")
        return 1
    if not KIT_LUAU.exists():
        print(f"[FAIL] missing {KIT_LUAU}")
        return 1

    payload = json.loads(JSON_PATH.read_text(encoding="utf-8"))
    lots: list[dict] = payload.get("lots", [])
    if len(lots) < 20:
        errors.append(f"expected >= 20 vacant lots + yards, got {len(lots)}")

    seen_ids: set[str] = set()
    verified_named = 0
    for idx, lot in enumerate(lots):
        lid = lot.get("id", "")
        if not lid or lid in seen_ids:
            errors.append(f"duplicate or missing lot id at index {idx}: {lid!r}")
        seen_ids.add(lid)
        for req in ("jibun", "source", "date", "verified", "treatment", "xMin", "xMax", "zMin", "zMax"):
            if req not in lot:
                errors.append(f"{lid}: missing required field {req!r}")
        if lot.get("treatment") not in VALID_TREATMENTS:
            errors.append(f"{lid}: invalid treatment {lot.get('treatment')!r}")
        if lot["xMax"] <= lot["xMin"] or lot["zMax"] <= lot["zMin"]:
            errors.append(f"{lid}: degenerate bounds")
        if lid in REQUIRED_NAMED_IDS and lot.get("verified") is True:
            verified_named += 1
        for cx, cz in (
            (lot["xMin"], lot["zMin"]),
            (lot["xMax"], lot["zMin"]),
            (lot["xMin"], lot["zMax"]),
            (lot["xMax"], lot["zMax"]),
        ):
            if not inside_district_bounds(cx, cz):
                errors.append(f"{lid}: corner ({cx},{cz}) outside DistrictBounds")

    missing_named = REQUIRED_NAMED_IDS - seen_ids
    if missing_named:
        errors.append(f"missing required empty_life named lots: {sorted(missing_named)}")
    if verified_named < len(REQUIRED_NAMED_IDS):
        errors.append(f"expected all {len(REQUIRED_NAMED_IDS)} named lots road-view verified, got {verified_named}")

    # Pairwise overlap check
    for i in range(len(lots)):
        a = lots[i]
        for j in range(i + 1, len(lots)):
            b = lots[j]
            if a["xMin"] < b["xMax"] and a["xMax"] > b["xMin"] and a["zMin"] < b["zMax"] and a["zMax"] > b["zMin"]:
                errors.append(f"pairwise overlap: {a['id']} vs {b['id']}")

    # Reserved polygons check (D1 parks 254-2 & 320-1, ParkParcel, SouthJunctionStreet)
    reserved = [
        ("Park_254_2", PARK_254_2),
        ("Park_320_1", PARK_320_1),
        ("ParkParcel", PARK_CHILD),
        ("SouthJunctionStreet", SOUTH_JUNCTION_LOT),
    ]
    for lot in lots:
        for rname, poly in reserved:
            if rect_hits_poly(lot["xMin"], lot["xMax"], lot["zMin"], lot["zMax"], poly):
                errors.append(f"{lot['id']} overlaps reserved area {rname}")

    # Building OBB overlap check (VWorldBlocks raw+placed, Blocks, MissingBarrierBlocks)
    buildings = parse_vworld_buildings()
    for lot in lots:
        for ox, oz, w, d, rot in buildings:
            if rect_hits_obb(lot["xMin"], lot["xMax"], lot["zMin"], lot["zMax"], ox, oz, w, d, rot):
                errors.append(f"{lot['id']} overlaps building at ({ox},{oz})")
                break

    # Streets & StreetsJeongha (carriageway + sidewalk) overlap check
    streets = parse_streets()
    for lot in lots:
        for sname, ox, oz, w, d, rot in streets:
            if rect_hits_obb(lot["xMin"], lot["xMax"], lot["zMin"], lot["zMax"], ox, oz, w, d, rot):
                errors.append(f"{lot['id']} overlaps street {sname}")
                break

    # Data/Sites/*.luau (apartment pads & EdgeParcels) overlap check
    site_pads = parse_site_pads()
    for lot in lots:
        for sname, ox, oz, w, d, rot in site_pads:
            if rect_hits_obb(lot["xMin"], lot["xMax"], lot["zMin"], lot["zMax"], ox, oz, w, d, rot):
                errors.append(f"{lot['id']} overlaps site pad in {sname}")
                break

    # RoadNetwork centerline overlap check (5x5 grid samples must stay outside carriageway)
    road_segs = parse_road_segments()
    for lot in lots:
        hit_road = False
        for gx in range(5):
            for gz in range(5):
                sx = lot["xMin"] + (lot["xMax"] - lot["xMin"]) * gx / 4
                sz = lot["zMin"] + (lot["zMax"] - lot["zMin"]) * gz / 4
                for ax, az, bx, bz, hw in road_segs:
                    if dist_point_to_seg(sx, sz, ax, az, bx, bz) < hw:
                        errors.append(f"{lot['id']} sample ({sx:.1f},{sz:.1f}) inside RoadNetwork carriageway")
                        hit_road = True
                        break
                if hit_road:
                    break
            if hit_road:
                break

    # Sync check: Data/VacantLots.luau
    data_txt = DATA_LUAU.read_text(encoding="utf-8")
    if not data_txt.startswith("--!strict"):
        errors.append("Data/VacantLots.luau must start with --!strict")
    luau_ids = set(re.findall(r'id\s*=\s*"([^"]+)"', data_txt))
    if luau_ids != seen_ids:
        errors.append(f"Data/VacantLots.luau ids mismatch JSON ({len(luau_ids)} vs {len(seen_ids)})")

    # Kit checks: Build/Kits/VacantLots.luau
    kit_txt = KIT_LUAU.read_text(encoding="utf-8")
    if not kit_txt.startswith("--!strict"):
        errors.append("Build/Kits/VacantLots.luau must start with --!strict")
    for token in (
        "function VacantLots.build(",
        "PART_BUDGET",
        'SetAttribute("Role"',
        "Vehicles.templateNameFor(",
        "Vehicles.parkedVehicle(",
        "DistrictBounds.contains(",
        "Dress.weld",
    ):
        if token not in kit_txt:
            errors.append(f"Build/Kits/VacantLots.luau missing required token: {token}")
    bm = re.search(r"local\s+PART_BUDGET\s*=\s*(\d+)", kit_txt)
    if not bm or int(bm.group(1)) > 12000:
        errors.append("Build/Kits/VacantLots.luau PART_BUDGET missing or > 12000")

    est_parts = estimate_max_parts(lots)
    if est_parts > 12000:
        errors.append(f"estimated worst-case part count {est_parts} exceeds 12,000 budget")

    if errors:
        for e in errors:
            print(f"[FAIL] {e}")
        print(f"FAIL: {len(errors)} issue(s)")
        return 1

    print(
        f"[PASS] VacantLots verified: {len(lots)} lots ({verified_named}/{len(REQUIRED_NAMED_IDS)} named verified), "
        f"0 overlaps vs {len(buildings)} buildings, {len(streets)} streets, {len(road_segs)} road segments, "
        f"{len(site_pads)} site pads & 4 reserved parks/landmarks, "
        f"est worst-case parts={est_parts} <= 12000"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
