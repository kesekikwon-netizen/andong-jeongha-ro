#!/usr/bin/env python3
"""Surveyor road audit inside the Jeongha-dong perimeter barrier.

Compares every road segment (Streets.luau, StreetsJeongha.luau, RoadNetwork.luau)
against:
  1. VWorld cadastral road parcels (LP_PA_CBND_BUBUN, jibun ending with '도') — PRIMARY
  2. VWorld planned urban roads (LT_C_UPISUQ151) — FALLBACK where cadastral lacks coverage
  3. Kakao RoadView nodes (roadview_2026-12-25_gangnamdong_nodes.json)
  4. All building footprints (VWorldBlocks.luau, Andong/Buildings/*.luau, school-main)
     for the hard gate roadOnBuildings == 0.

Also identifies all 54 apartment-complex internal roads / dead-end stubs
(verified=false) inside the barrier and computes exact public-road gate
connection points for lane nature (Data/Sites).

Outputs: data/observations/road_check.json
"""

from __future__ import annotations

import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ORIGIN_LAT, ORIGIN_LON = 36.549777, 128.731262

# DistrictBounds L-polygon (m)
X_MIN, X_STEP, X_MAX = -256.0, -105.0, 532.0
Z_MIN, Z_STEP, Z_MAX = -258.0, 115.0, 346.0

# Verified physical/parcel exceptions that must NOT be blindly forced to parcel ROW.
# Each entry records exact measured clearance/verge reason and is reported in `unsettled`.
DOCUMENTED_EXCEPTIONS: dict[str, dict[str, object]] = {
    "Streets:SchoolNorth": {
        "reason": (
            "school-main north perimeter fence sits at +10.60m south of centreline "
            "(cadastral parcel south edge +11.45m); per verdict_street_2 sidewalk "
            "narrowed 3.5m->3.1m (ROW 21.20m) for 0.00m fence clearance "
            "(carriageway 15.0m has +3.10m clearance, centre diff 0.14m)"
        ),
        "signed_centre_offset_m": -0.14,
        "fence_clearance_car_m": 3.10,
        "fence_clearance_row_m": 0.00,
    },
    "RoadNetwork:001": {
        "reason": (
            "대로2류 landscaped boulevard parcel is 35.97m wide (20.0m 6-lane carriageway "
            "+ 2x5.0m sidewalks = 30.0m built paved ROW + 5.97m central median/green verge "
            "buffer); do not widen asphalt or sidewalks across green verge"
        ),
        "built_row_m": 30.0,
        "verge_buffer_m": 5.97,
    },
    "RoadNetwork:003": {
        "reason": (
            "대로2류 boulevard parcel flares 30.05m->36.00m (median 33.09m) for bus-bay/"
            "turn-lane verge on east side while built paved ROW matches 충효로 south (002) "
            "at 20.0m carriageway + 2x5.0m sidewalks = 30.0m; centreline aligned within 0.5m"
        ),
        "built_row_m": 30.0,
        "verge_flare_range_m": [30.05, 36.0],
    },
    "RoadNetwork:013": {
        "reason": (
            "13.0m skewed T-junction flare connecting 강남14길 (중로2류 775-1도) to "
            "강남13길 (소로2류 775-2도); parcel width flares from 13.4m to 37.2m across "
            "the 13m transition"
        ),
    },
    "RoadNetwork:026": {
        "reason": (
            "29.9m connector from 강남11길 (소로2류) into 정하로 (대로2류) junction flare; "
            "no overlapping LP_PA_CBND_BUBUN '도' parcel in vworld_cadastral_core.json "
            "and LT_C_UPISUQ151 flares 8.5m->34.6m"
        ),
    },
}


def in_barrier(x: float, z: float, ins: float = 0.0) -> bool:
    in_a = (X_MIN + ins <= x <= X_MAX - ins) and (Z_MIN + ins <= z <= Z_STEP - ins)
    in_b = (X_STEP + ins <= x <= X_MAX - ins) and (Z_MIN + ins <= z <= Z_MAX - ins)
    return in_a or in_b


def clip_segment_to_barrier(
    ax: float, az: float, bx: float, bz: float, samples: int = 32
) -> list[tuple[tuple[float, float], tuple[float, float]]]:
    """Clip a line segment to the L-shaped DistrictBounds polygon (matching RoadNet.luau)."""
    if in_barrier(ax, az) and in_barrier(bx, bz):
        # Check midpoint too (L-polygon is non-convex near inner corner -105, 115)
        mx, mz = 0.5 * (ax + bx), 0.5 * (az + bz)
        if in_barrier(mx, mz):
            return [((ax, az), (bx, bz))]
    segs: list[tuple[tuple[float, float], tuple[float, float]]] = []
    cur_start: tuple[float, float] | None = None
    prev_pt = (ax, az)
    prev_in = in_barrier(ax, az)
    if prev_in:
        cur_start = prev_pt
    for k in range(1, samples + 1):
        t = k / samples
        pt = (ax + (bx - ax) * t, az + (bz - az) * t)
        now_in = in_barrier(pt[0], pt[1])
        if now_in and not prev_in:
            cur_start = pt
        elif not now_in and prev_in and cur_start is not None:
            segs.append((cur_start, prev_pt))
            cur_start = None
        prev_pt, prev_in = pt, now_in
    if prev_in and cur_start is not None:
        segs.append((cur_start, prev_pt))
    return [s for s in segs if math.hypot(s[1][0] - s[0][0], s[1][1] - s[0][1]) >= 0.05]


def to_m(lon: float, lat: float) -> tuple[float, float]:
    e = (lon - ORIGIN_LON) * 111320.0 * math.cos(math.radians(ORIGIN_LAT))
    s = (ORIGIN_LAT - lat) * 110540.0
    return e, s


def strip_luau_comments(txt: str) -> str:
    return re.sub(r"--[^\n]*", "", txt)


def point_in_poly(x: float, z: float, ring: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(ring)
    j = n - 1
    for i in range(n):
        xi, zi = ring[i]
        xj, zj = ring[j]
        if ((zi > z) != (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi):
            inside = not inside
        j = i
    return inside


def dist_pt_seg(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
    abx, abz = bx - ax, bz - az
    l2 = abx * abx + abz * abz
    t = 0.0 if l2 < 1e-9 else max(0.0, min(1.0, ((px - ax) * abx + (pz - az) * abz) / l2))
    return math.hypot(px - (ax + abx * t), pz - (az + abz * t))


def rot_box_corners(x: float, z: float, w: float, d: float, ry: float) -> list[tuple[float, float]]:
    r = math.radians(ry)
    c, s = math.cos(r), math.sin(r)
    hw, hd = w * 0.5, d * 0.5
    return [
        (x + sx * hw * c + sz * hd * s, z - sx * hw * s + sz * hd * c)
        for sx, sz in ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0))
    ]


def seg_box(ax: float, az: float, bx: float, bz: float, w: float) -> list[tuple[float, float]] | None:
    dx, dz = bx - ax, bz - az
    ln = math.hypot(dx, dz)
    if ln < 1e-9:
        return None
    ux, uz = dx / ln, dz / ln
    nx, nz = -uz, ux
    hw = w * 0.5
    return [
        (ax + nx * hw, az + nz * hw),
        (bx + nx * hw, bz + nz * hw),
        (bx - nx * hw, bz - nz * hw),
        (ax - nx * hw, az - nz * hw),
    ]


def bbox_of(pts: list[tuple[float, float]]) -> tuple[float, float, float, float]:
    xs = [p[0] for p in pts]
    zs = [p[1] for p in pts]
    return (min(xs), min(zs), max(xs), max(zs))


def bbox_hit(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> bool:
    return not (a[2] < b[0] or b[2] < a[0] or a[3] < b[1] or b[3] < a[1])


def ensure_ccw(c: list[tuple[float, float]]) -> list[tuple[float, float]]:
    area2 = sum(
        c[i][0] * c[(i + 1) % len(c)][1] - c[(i + 1) % len(c)][0] * c[i][1]
        for i in range(len(c))
    )
    return c if area2 > 0 else c[::-1]


def sat_overlap(ca: list[tuple[float, float]], cb: list[tuple[float, float]]) -> bool:
    for poly in (ca, cb):
        n = len(poly)
        for i in range(n):
            ex = poly[(i + 1) % n][0] - poly[i][0]
            ez = poly[(i + 1) % n][1] - poly[i][1]
            ln = math.hypot(ex, ez)
            if ln < 1e-9:
                continue
            ax, az = -ez / ln, ex / ln
            pa = [p[0] * ax + p[1] * az for p in ca]
            pb = [p[0] * ax + p[1] * az for p in cb]
            if max(pa) <= min(pb) + 1e-6 or max(pb) <= min(pa) + 1e-6:
                return False
    return True


def clip_poly(
    subject: list[tuple[float, float]], clipper: list[tuple[float, float]]
) -> list[tuple[float, float]]:
    def inside(p: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> bool:
        return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) >= 0.0

    def inter(
        p1: tuple[float, float],
        p2: tuple[float, float],
        a: tuple[float, float],
        b: tuple[float, float],
    ) -> tuple[float, float]:
        x1, y1 = p1
        x2, y2 = p2
        x3, y3 = a
        x4, y4 = b
        den = (x2 - x1) * (y4 - y3) - (y2 - y1) * (x4 - x3)
        if abs(den) < 1e-12:
            return p2
        t = ((x3 - x1) * (y4 - y3) - (y3 - y1) * (x4 - x3)) / den
        return (x1 + t * (x2 - x1), y1 + t * (y2 - y1))

    out = list(subject)
    for i in range(len(clipper)):
        a, b = clipper[i], clipper[(i + 1) % len(clipper)]
        inp = out
        out = []
        if not inp:
            break
        for j in range(len(inp)):
            p1, p2 = inp[j], inp[(j + 1) % len(inp)]
            pin1, pin2 = inside(p1, a, b), inside(p2, a, b)
            if pin1:
                out.append(p1)
                if not pin2:
                    out.append(inter(p1, p2, a, b))
            elif pin2:
                out.append(inter(p1, p2, a, b))
    return out


def overlap_area(pa: list[tuple[float, float]], pb: list[tuple[float, float]]) -> float:
    if not sat_overlap(pa, pb):
        return 0.0
    cl = clip_poly(ensure_ccw(pa), ensure_ccw(pb))
    if len(cl) < 3:
        return 0.0
    return (
        abs(
            sum(
                cl[i][0] * cl[(i + 1) % len(cl)][1] - cl[(i + 1) % len(cl)][0] * cl[i][1]
                for i in range(len(cl))
            )
        )
        * 0.5
    )


def load_all_buildings() -> list[dict]:
    """Load all building footprints inside/near barrier: VWorldBlocks + Andong/Buildings + school-main."""
    bldgs: list[dict] = []

    # 1. VWorldBlocks.luau (406 core buildings)
    vw_txt = strip_luau_comments((ROOT / "src/shared/Data/VWorldBlocks.luau").read_text(encoding="utf-8"))
    depth, start = 0, -1
    for i, ch in enumerate(vw_txt):
        if ch == "{":
            depth += 1
            if depth == 2:
                start = i
        elif ch == "}":
            if depth == 2 and start >= 0:
                blk = vw_txt[start : i + 1]
                start = -1
                id_m = re.search(r'id\s*=\s*"([^"]+)"', blk)
                nm_m = re.search(r'name\s*=\s*"([^"]*)"', blk)
                rot_m = re.search(r"rotationY\s*=\s*(-?[0-9.]+)", blk)
                ox_m = re.search(r"offsetX\s*=\s*(-?[0-9.]+)", blk)
                oz_m = re.search(r"offsetZ\s*=\s*(-?[0-9.]+)", blk)
                w_m = re.search(r"width\s*=\s*([0-9.]+)", blk)
                d_m = re.search(r"depth\s*=\s*([0-9.]+)", blk)
                if ox_m and oz_m and w_m and d_m:
                    ox, oz = float(ox_m.group(1)), float(oz_m.group(1))
                    w, d = float(w_m.group(1)), float(d_m.group(1))
                    rot = float(rot_m.group(1)) if rot_m else 0.0
                    obb = rot_box_corners(ox, oz, w, d, rot)
                    bldgs.append(
                        {
                            "src": "VWorldBlocks",
                            "id": id_m.group(1) if id_m else "",
                            "name": nm_m.group(1) if nm_m else "",
                            "poly": obb,
                            "bbox": bbox_of(obb),
                        }
                    )
            depth -= 1

    # 2. Andong/Buildings/*.luau inside/near barrier
    bdir = ROOT / "src/shared/Data/Andong/Buildings"
    if bdir.exists():
        for p in sorted(bdir.glob("*.luau")):
            if p.name == "init.luau":
                continue
            for line in p.read_text(encoding="utf-8").splitlines():
                if "offsetX" not in line:
                    continue
                ox_m = re.search(r"offsetX\s*=\s*(-?[0-9.]+)", line)
                oz_m = re.search(r"offsetZ\s*=\s*(-?[0-9.]+)", line)
                if not (ox_m and oz_m):
                    continue
                ox, oz = float(ox_m.group(1)), float(oz_m.group(1))
                if not (X_MIN - 25.0 <= ox <= X_MAX + 25.0 and Z_MIN - 25.0 <= oz <= Z_MAX + 25.0):
                    continue
                id_m = re.search(r'id\s*=\s*"([^"]+)"', line)
                nm_m = re.search(r'name\s*=\s*"([^"]*)"', line)
                rot_m = re.search(r"rotationY\s*=\s*(-?[0-9.]+)", line)
                w_m = re.search(r"width\s*=\s*([0-9.]+)", line)
                d_m = re.search(r"depth\s*=\s*([0-9.]+)", line)
                if not (w_m and d_m):
                    continue
                w, d = float(w_m.group(1)), float(d_m.group(1))
                rot = float(rot_m.group(1)) if rot_m else 0.0
                obb = rot_box_corners(ox, oz, w, d, rot)
                bldgs.append(
                    {
                        "src": f"Andong/{p.stem}",
                        "id": id_m.group(1) if id_m else "",
                        "name": nm_m.group(1) if nm_m else "",
                        "poly": obb,
                        "bbox": bbox_of(obb),
                    }
                )

    # 3. school-main (Blocks.luau: pivot=(0,0), rotationY=+6.5 deg)
    r = math.radians(6.5)
    c, s = math.cos(r), math.sin(r)
    school_boxes = [
        ("MainBuilding", 53.5, -32.7, 101.4, 12.2),
        ("WestWing", 6.9, -4.0, 12.8, 45.2),
        ("SouthAnnex", 6.9, 33.9, 20.6, 29.5),
        ("EastGatehouse", 100.2, 46.8, 7.5, 7.5),
        ("EastBlueRoofAnnex", 99.3, 36.2, 6.0, 11.6),
        ("WestGatehouse", 0.2, 0.1, 4.9, 8.9),
        ("NorthShed", 78.0, -40.2, 22.0, 6.4),
        ("NWAnnex", 22.4, -39.7, 7.9, 6.8),
        ("Fence", 50.2, 1.2, 108.5, 106.5),
    ]
    for nm, ox, oz, w, d in school_boxes:
        pts = [
            (
                (ox + sx * w * 0.5) * c + (oz + sz * d * 0.5) * s,
                -(ox + sx * w * 0.5) * s + (oz + sz * d * 0.5) * c,
            )
            for sx, sz in ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0))
        ]
        bldgs.append(
            {
                "src": "school-main",
                "id": f"school:{nm}",
                "name": f"안동강남초등학교:{nm}",
                "poly": pts,
                "bbox": bbox_of(pts),
            }
        )
    return bldgs


def check_road_on_buildings(public_roads: list[dict], bldgs: list[dict]) -> list[dict]:
    """Check carriageway (asphalt) OBB overlap against every building footprint inside barrier."""
    hits: list[dict] = []
    for r in public_roads:
        pts = r["pts"]
        for i in range(len(pts) - 1):
            clipped = clip_segment_to_barrier(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])
            for (ax, az), (bx, bz) in clipped:
                cbox = seg_box(ax, az, bx, bz, r["width"])
                if not cbox:
                    continue
                cbb = bbox_of(cbox)
                for b in bldgs:
                    if not bbox_hit(cbb, b["bbox"]):
                        continue
                    area = overlap_area(cbox, b["poly"])
                    if area > 0.01:
                        hits.append(
                            {
                                "road_id": r["id"],
                                "road_name": r["name"],
                                "segment_index": i,
                                "building_source": b["src"],
                                "building_id": b["id"],
                                "building_name": b["name"],
                                "overlap_m2": round(area, 2),
                            }
                        )
    return hits


def parse_streets_file(path: Path, source_label: str) -> list[dict]:
    txt = strip_luau_comments(path.read_text(encoding="utf-8"))
    out = []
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
    for block in blocks:
        nm_m = re.search(r'name\s*=\s*"([^"]+)"', block)
        len_m = re.search(r"\blength\s*=\s*([0-9.]+)", block)
        if not nm_m or not len_m:
            continue
        name = nm_m.group(1)
        vertical = bool(re.search(r"\bvertical\s*=\s*true", block))
        rot_m = re.search(r"\brotationY\s*=\s*(-?[0-9.]+)", block)
        rot = float(rot_m.group(1)) if rot_m else 0.0
        length = float(len_m.group(1))
        width = float(re.search(r"\bwidth\s*=\s*([0-9.]+)", block).group(1))
        sw_m = re.search(r"\bsidewalk\s*=\s*([0-9.]+)", block)
        sw = float(sw_m.group(1)) if sw_m else 2.0
        cl_m = re.search(r'\bcenterLine\s*=\s*"([^"]+)"', block)
        center_line = cl_m.group(1) if cl_m else "white-dash"
        if vertical:
            base = float(re.search(r"\bx\s*=\s*(-?[0-9.]+)", block).group(1))
            center = float(re.search(r"\bzCenter\s*=\s*(-?[0-9.]+)", block).group(1))
            if name == "SchoolEast":
                base -= 0.1
            px, pz = base, center
            ax, az = base, center - length / 2
            bx, bz = base, center + length / 2
        else:
            base = float(re.search(r"\bz\s*=\s*(-?[0-9.]+)", block).group(1))
            center = float(re.search(r"\bxCenter\s*=\s*(-?[0-9.]+)", block).group(1))
            px, pz = center, base
            ax, az = center - length / 2, base
            bx, bz = center + length / 2, base
        th = math.radians(rot)
        c, s = math.cos(th), math.sin(th)

        def rot_pt(x: float, z: float) -> tuple[float, float]:
            dx, dz = x - px, z - pz
            return (px + dx * c + dz * s, pz - dx * s + dz * c)

        p0, p1 = rot_pt(ax, az), rot_pt(bx, bz)
        if not (in_barrier(*p0) or in_barrier(*p1)):
            continue
        out.append(
            {
                "id": f"{source_label}:{name}",
                "source": source_label,
                "name": name,
                "width": width,
                "walk": sw,
                "verified": source_label == "Streets",
                "centerLine": center_line,
                "schoolZone": bool(re.search(r"\bschoolZone\s*=\s*true", block))
                or name in ("SchoolEast", "SchoolNorth", "SchoolWest"),
                "pts": [p0, p1],
            }
        )
    return out


def parse_roadnetwork(path: Path) -> list[dict]:
    txt = strip_luau_comments(path.read_text(encoding="utf-8"))
    # Parse balanced depth-2 table entries inside `local RoadNetwork = { ... }`
    # (supports both compact single-line and stylua-formatted multi-line entries).
    tbl_start = txt.find("local RoadNetwork")
    if tbl_start < 0:
        return []
    body = txt[tbl_start:]
    blocks = []
    depth = 0
    start = -1
    for i, ch in enumerate(body):
        if ch == "{":
            depth += 1
            if depth == 2:
                start = i
        elif ch == "}":
            if depth == 2 and start >= 0:
                blocks.append(body[start : i + 1])
                start = -1
            depth -= 1
            if depth == 0 and blocks:
                break
    out = []
    idx = 0
    for block in blocks:
        if "points" not in block:
            continue
        nm_m = re.search(r'name\s*=\s*"([^"]*)"', block)
        w_m = re.search(r"\bwidth\s*=\s*([0-9.]+)", block)
        wk_m = re.search(r"\bwalk\s*=\s*([0-9.]+)", block)
        ver_m = re.search(r"\bverified\s*=\s*(true|false)", block)
        pts_m = re.search(r"\bpoints\s*=\s*\{(.*)\}", block, re.S)
        if not (nm_m and w_m and wk_m and ver_m and pts_m):
            continue
        idx += 1
        name = nm_m.group(1)
        w = float(w_m.group(1))
        walk = float(wk_m.group(1))
        ver = ver_m.group(1) == "true"
        pts = [(float(x), float(z)) for x, z in re.findall(r"\{\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*,?\s*\}", pts_m.group(1))]
        if not any(in_barrier(x, z) for x, z in pts):
            continue
        out.append(
            {
                "id": f"RoadNetwork:{idx:03d}",
                "rnIndex": idx,
                "source": "RoadNetwork",
                "name": name,
                "width": w,
                "walk": walk,
                "verified": ver,
                "centerLine": "yellow-solid" if w >= 7.5 else "none",
                "schoolZone": False,
                "pts": pts,
            }
        )
    return out


def load_polygons(cad: dict, layer: str, road_only_jibun: bool = False) -> list[dict]:
    polys = []
    for f in cad["layers"].get(layer, []):
        props = f.get("properties") or {}
        if road_only_jibun:
            jibun = str(props.get("jibun") or "")
            if not jibun.endswith("도"):
                continue
        geom = f.get("geometry") or {}
        gtype = geom.get("type")
        coords = geom.get("coordinates") or []
        ring_groups = coords if gtype == "MultiPolygon" else [coords]
        for rings in ring_groups:
            if not rings:
                continue
            outer = [to_m(q[0], q[1]) for q in rings[0]]
            holes = [[to_m(q[0], q[1]) for q in h] for h in rings[1:]]
            xs = [p[0] for p in outer]
            zs = [p[1] for p in outer]
            polys.append(
                {
                    "outer": outer,
                    "holes": holes,
                    "bbox": (min(xs), min(zs), max(xs), max(zs)),
                    "dgm_nm": props.get("dgm_nm") or "",
                    "jibun": props.get("jibun") or "",
                }
            )
    return polys


def poly_contains(x: float, z: float, poly: dict) -> bool:
    x0, z0, x1, z1 = poly["bbox"]
    if x < x0 or x > x1 or z < z0 or z > z1:
        return False
    if not point_in_poly(x, z, poly["outer"]):
        return False
    for h in poly["holes"]:
        if point_in_poly(x, z, h):
            return False
    return True


def ray_dist_exact(
    px: float,
    pz: float,
    rx: float,
    rz: float,
    hit_poly: dict,
    polys: list[dict],
    max_d: float = 22.0,
) -> float:
    """Measure exact perpendicular distance to polygon boundary (~0.001m accuracy)."""

    def is_in(d: float) -> bool:
        qx = px + rx * d
        qz = pz + rz * d
        if poly_contains(qx, qz, hit_poly):
            return True
        for other in polys:
            if other is not hit_poly and poly_contains(qx, qz, other):
                return True
        return False

    lo = 0.0
    hi: float | None = None
    d = 0.25
    while d <= max_d:
        if not is_in(d):
            hi = d
            break
        lo = d
        d += 0.25
    if hi is None:
        return max_d
    for _ in range(8):
        mid = 0.5 * (lo + hi)
        if is_in(mid):
            lo = mid
        else:
            hi = mid
    return 0.5 * (lo + hi)


def sample_corridor_metrics(
    pts: list[tuple[float, float]],
    polys: list[dict],
) -> dict:
    """Measure lateral centre offset and full ROW width against road polygons along polyline."""
    centre_offsets = []
    signed_offsets = []
    row_widths = []
    inside_count = 0
    total_samples = 0
    classes = set()

    for i in range(len(pts) - 1):
        ax, az = pts[i]
        bx, bz = pts[i + 1]
        seg_len = math.hypot(bx - ax, bz - az)
        if seg_len < 0.5:
            continue
        dx, dz = (bx - ax) / seg_len, (bz - az) / seg_len
        rx, rz = -dz, dx
        trim_s = 12.0 if i == 0 and seg_len > 28.0 else 0.0
        trim_e = 12.0 if i == len(pts) - 2 and seg_len > 28.0 else 0.0
        usable = seg_len - trim_s - trim_e
        if usable < 1.0:
            trim_s, trim_e, usable = 0.0, 0.0, seg_len
        n = max(1, min(14, int(usable / 8.0) + 1))
        for k in range(n):
            u = trim_s + usable * (k + 0.5) / n
            px, pz = ax + dx * u, az + dz * u
            if not in_barrier(px, pz):
                continue
            total_samples += 1
            hit_poly = None
            for poly in polys:
                if poly_contains(px, pz, poly):
                    hit_poly = poly
                    break
            if not hit_poly:
                continue
            inside_count += 1
            if hit_poly["dgm_nm"]:
                classes.add(hit_poly["dgm_nm"])
            d_pos = ray_dist_exact(px, pz, rx, rz, hit_poly, polys, max_d=22.0)
            d_neg = ray_dist_exact(px, pz, -rx, -rz, hit_poly, polys, max_d=22.0)
            # Reject intersection flares (>= 20.5m on one side or total > 40m)
            if d_pos < 20.5 and d_neg < 20.5 and (d_pos + d_neg) <= 40.0:
                row_widths.append(d_pos + d_neg)
                signed_offsets.append((d_pos - d_neg) * 0.5)
                centre_offsets.append(abs(d_pos - d_neg) * 0.5)

    def med(vals: list[float]) -> float | None:
        if not vals:
            return None
        s = sorted(vals)
        m = len(s) // 2
        return s[m] if len(s) % 2 == 1 else (s[m - 1] + s[m]) * 0.5

    c_med = med(centre_offsets)
    cs_med = med(signed_offsets)
    w_med = med(row_widths)
    return {
        "samples": total_samples,
        "inside_ratio": round(inside_count / max(total_samples, 1), 3),
        "centre_diff_m": round(c_med, 2) if c_med is not None else None,
        "centre_signed_m": round(cs_med, 2) if cs_med is not None else None,
        "centre_max_m": round(max(centre_offsets), 2) if centre_offsets else None,
        "row_width_m": round(w_med, 2) if w_med is not None else None,
        "plan_classes": sorted(classes),
    }


def main() -> None:
    cad = json.loads((ROOT / "data/observations/vworld_cadastral_core.json").read_text(encoding="utf-8"))
    rv_nodes_raw = json.loads(
        (ROOT / "data/observations/roadview_2026-12-25_gangnamdong_nodes.json").read_text(encoding="utf-8")
    )
    rv_pts = []
    if isinstance(rv_nodes_raw, dict):
        items = rv_nodes_raw.get("nodes") or rv_nodes_raw.get("items") or list(rv_nodes_raw.values())
    else:
        items = rv_nodes_raw
    for nd in items:
        if isinstance(nd, dict):
            if "x" in nd and "z" in nd:
                rv_pts.append((float(nd["x"]), float(nd["z"])))
            elif "lon" in nd and "lat" in nd:
                rv_pts.append(to_m(float(nd["lon"]), float(nd["lat"])))
            elif "wgsx" in nd and "wgsy" in nd:
                rv_pts.append(to_m(float(nd["wgsx"]), float(nd["wgsy"])))

    planned_polys = load_polygons(cad, "LT_C_UPISUQ151", road_only_jibun=False)
    cadastral_road_polys = load_polygons(cad, "LP_PA_CBND_BUBUN", road_only_jibun=True)
    buildings = load_all_buildings()

    roads = (
        parse_streets_file(ROOT / "src/shared/Data/Streets.luau", "Streets")
        + parse_streets_file(ROOT / "src/shared/Data/StreetsJeongha.luau", "StreetsJeongha")
        + parse_roadnetwork(ROOT / "src/shared/Data/RoadNetwork.luau")
    )

    # Public roads = Streets + StreetsJeongha (in barrier) + RoadNetwork verified=true
    public_roads = [r for r in roads if r["verified"] or r["source"] in ("Streets", "StreetsJeongha")]
    bldg_hits = check_road_on_buildings(public_roads, buildings)

    def end_connections(road: dict, end_idx: int, pool: list[dict]) -> list[str]:
        px, pz = road["pts"][0] if end_idx == 0 else road["pts"][-1]
        hits = []
        for other in pool:
            if other["id"] == road["id"]:
                continue
            for i in range(len(other["pts"]) - 1):
                d = dist_pt_seg(
                    px, pz, other["pts"][i][0], other["pts"][i][1], other["pts"][i + 1][0], other["pts"][i + 1][1]
                )
                if d <= other["width"] * 0.5 + 3.0:
                    hits.append(other["id"])
                    break
        return hits

    records = []
    gate_connections = []
    worst_public = []
    worst_public_raw = []
    unsettled = []

    for r in roads:
        pts = r["pts"]
        total_len = sum(
            math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)
        )
        plan_m = sample_corridor_metrics(pts, planned_polys)
        cad_m = sample_corridor_metrics(pts, cadastral_road_polys)

        rv_dists = []
        for i in range(len(pts) - 1):
            mx, mz = (pts[i][0] + pts[i + 1][0]) * 0.5, (pts[i][1] + pts[i + 1][1]) * 0.5
            best_rv = 1e9
            for rx, rz in rv_pts:
                d = math.hypot(mx - rx, mz - rz)
                if d < best_rv:
                    best_rv = d
            rv_dists.append(best_rv)
        rv_min = round(min(rv_dists), 2) if rv_dists else None

        model_row = round(r["width"] + 2.0 * r["walk"], 2)
        plan_w_diff = round(model_row - plan_m["row_width_m"], 2) if plan_m["row_width_m"] is not None else None
        cad_w_diff = round(model_row - cad_m["row_width_m"], 2) if cad_m["row_width_m"] is not None else None

        c0 = end_connections(r, 0, public_roads)
        c1 = end_connections(r, 1, public_roads)
        at_barrier_0 = not in_barrier(pts[0][0], pts[0][1], ins=4.0)
        at_barrier_1 = not in_barrier(pts[-1][0], pts[-1][1], ins=4.0)

        # All 54 verified=false RoadNetwork entries are filtered out by RoadNet.luau.
        is_unverified_rn = r["source"] == "RoadNetwork" and (not r["verified"])
        is_complex_internal = is_unverified_rn and (
            bool(r["name"])
            or (plan_m["inside_ratio"] < 0.30 and cad_m["inside_ratio"] < 0.30)
            or bool(c0 or c1)
        )
        is_dead_end_stub = is_unverified_rn and (not is_complex_internal)

        # Gate connection points where any removed complex/stub road meets a public road inside the barrier
        if is_unverified_rn:
            for eidx, conns in ((0, c0), (1, c1)):
                if conns:
                    gx, gz = pts[0] if eidx == 0 else pts[-1]
                    if in_barrier(gx, gz):
                        gate_connections.append(
                            {
                                "complex_road_id": r["id"],
                                "complex_name": r["name"] or "(unnamed complex way)",
                                "public_road_ids": conns,
                                "gate_xz_m": [round(gx, 2), round(gz, 2)],
                                "owner_lane": "nature (Data/Sites)",
                            }
                        )

        # Primary source: cadastral LP_PA_CBND_BUBUN first; planned LT_C_UPISUQ151 fallback only where cadastral missing
        if cad_m["row_width_m"] is not None:
            primary_source = "cadastral_LP_PA_CBND_BUBUN"
            primary_c_err = cad_m["centre_diff_m"]
            primary_w_diff = cad_w_diff
        elif plan_m["row_width_m"] is not None:
            primary_source = "planned_LT_C_UPISUQ151"
            primary_c_err = plan_m["centre_diff_m"]
            primary_w_diff = plan_w_diff
        else:
            primary_source = "none"
            primary_c_err = None
            primary_w_diff = None

        rec = {
            "id": r["id"],
            "source": r["source"],
            "name": r["name"],
            "verified_geometry": r["verified"],
            "length_m": round(total_len, 2),
            "carriageway_width_m": r["width"],
            "sidewalk_each_m": r["walk"],
            "model_row_width_m": model_row,
            "lanes_est": 4 if r["width"] >= 14 else (2 if r["width"] >= 7.0 else 1),
            "primary_reference": primary_source,
            "paint": {
                "center_line": r["centerLine"],
                "school_zone": r["schoolZone"],
                "roadview_nearest_m": rv_min,
                "roadview_verified": rv_min is not None and rv_min <= 8.0 and r["source"] == "Streets",
            },
            "cadastral_parcel_LP_PA_CBND_BUBUN": cad_m,
            "planned_road_LT_C_UPISUQ151": plan_m,
            "diff_to_cadastral_row_width_m": cad_w_diff,
            "diff_to_planned_row_width_m": plan_w_diff,
            "endpoints": {
                "start_xz_m": [round(pts[0][0], 2), round(pts[0][1], 2)],
                "end_xz_m": [round(pts[-1][0], 2), round(pts[-1][1], 2)],
                "start_connects_public": c0,
                "end_connects_public": c1,
                "start_at_barrier": at_barrier_0,
                "end_at_barrier": at_barrier_1,
            },
            "classification": (
                "complex_internal_remove"
                if is_complex_internal
                else ("unverified_stub_remove" if is_dead_end_stub else "public_road")
            ),
        }
        records.append(rec)

        if rec["classification"] == "public_road":
            w_err = abs(primary_w_diff) if primary_w_diff is not None else None
            exceeds = (primary_c_err is not None and primary_c_err > 0.5) or (w_err is not None and w_err > 0.3)
            exc = DOCUMENTED_EXCEPTIONS.get(r["id"])
            if exceeds:
                item = {
                    "id": r["id"],
                    "name": r["name"],
                    "primary_reference": primary_source,
                    "centre_diff_m": primary_c_err,
                    "row_width_diff_m": primary_w_diff,
                    "model_row_m": model_row,
                    "cadastral_row_m": cad_m["row_width_m"],
                    "planned_row_m": plan_m["row_width_m"],
                    "documented_exception": bool(exc),
                }
                worst_public_raw.append(item)
                if not exc:
                    worst_public.append(item)
            if exc:
                entry = {"id": r["id"], "name": r["name"], **exc}
                unsettled.append(entry)
            elif plan_m["inside_ratio"] < 0.5 and cad_m["inside_ratio"] < 0.5:
                unsettled.append(
                    {
                        "id": r["id"],
                        "name": r["name"],
                        "reason": "no overlapping cadastral road parcel or planned road in vworld_cadastral_core.json",
                    }
                )
            elif cad_m["inside_ratio"] < 0.5 and plan_m["inside_ratio"] >= 0.5:
                unsettled.append(
                    {
                        "id": r["id"],
                        "name": r["name"],
                        "reason": f"no LP_PA_CBND_BUBUN '도' parcel in barrier; verified against LT_C_UPISUQ151 ({plan_m['row_width_m']}m)",
                    }
                )
            elif rv_min is None or rv_min > 15.0:
                unsettled.append(
                    {
                        "id": r["id"],
                        "name": r["name"],
                        "reason": f"lanes/paint not covered by roadview nodes (nearest node {rv_min}m)",
                    }
                )

    worst_public.sort(key=lambda x: (-(x["centre_diff_m"] or 0.0), -(abs(x["row_width_diff_m"] or 0.0))))
    worst_public_raw.sort(key=lambda x: (-(x["centre_diff_m"] or 0.0), -(abs(x["row_width_diff_m"] or 0.0))))

    summary = {
        "total_segments_in_barrier": len(records),
        "public_roads": sum(1 for r in records if r["classification"] == "public_road"),
        "complex_internal_to_remove": sum(1 for r in records if r["classification"] == "complex_internal_remove"),
        "unverified_stubs_to_remove": sum(1 for r in records if r["classification"] == "unverified_stub_remove"),
        "filtered_complex_and_stubs_total": sum(
            1 for r in records if r["classification"] in ("complex_internal_remove", "unverified_stub_remove")
        ),
        "gate_connection_points_for_nature": len(gate_connections),
        "public_exceeding_target_centre_0.5m_or_width_0.3m": len(worst_public),
        "public_exceeding_target_including_documented_exceptions": len(worst_public_raw),
        "road_on_buildings_hits": len(bldg_hits),
        "unsettled_items": len(unsettled),
    }

    payload = {
        "meta": {
            "date": "2026-12-26",
            "barrier_bounds_m": {
                "x_min": X_MIN,
                "x_step": X_STEP,
                "x_max": X_MAX,
                "z_min": Z_MIN,
                "z_step": Z_STEP,
                "z_max": Z_MAX,
            },
            "targets": {"centre_m": 0.5, "width_m": 0.3, "road_on_buildings": 0},
            "source_priority": "LP_PA_CBND_BUBUN (cadastral road parcel) primary; LT_C_UPISUQ151 (planned road) fallback",
            "sources": [
                {"file": "data/observations/vworld_cadastral_core.json (LP_PA_CBND_BUBUN)", "licence": "VWorld public API"},
                {"file": "data/observations/vworld_cadastral_core.json (LT_C_UPISUQ151)", "licence": "VWorld public API"},
                {"file": "data/observations/roadview_2026-12-25_gangnamdong_nodes.json", "licence": "Kakao RoadView public metadata"},
                {"file": "data/observations/roadview_2026-12-16_pass1.md", "licence": "Manual observation notes"},
            ],
        },
        "summary": summary,
        "road_on_buildings": bldg_hits,
        "worst_public_roads": worst_public,
        "gate_connections_for_nature": gate_connections,
        "unsettled": unsettled,
        "segments": records,
    }

    out_path = ROOT / "data/observations/road_check.json"
    out_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    print(f"\nWorst public roads exceeding target ({len(worst_public)} unexplained, {len(worst_public_raw)} raw):")
    for w in worst_public[:15]:
        print(" ", w)
    if bldg_hits:
        print(f"\nroadOnBuildings hits ({len(bldg_hits)}):")
        for h in bldg_hits[:15]:
            print(" ", h)


if __name__ == "__main__":
    main()
