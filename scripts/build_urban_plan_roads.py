#!/usr/bin/env python3
"""도시계획(LT_C_UPISUQ151/153) + 연속지적도(LP_PA_CBND_BUBUN) + OSM 코어 도로 통합 생성기.

입력:
  - data/observations/vworld_cadastral_core.json   (fetch_cadastral.py 산출)
  - data/tmp/RoadNetwork.bak.luau                  (기존 115개 로드뷰 주행선 백업)
  - src/shared/Data/Streets.luau / StreetsJeongha.luau
  - src/shared/Data/VWorldBlocks.luau              (406동 건물 OBB)
  - src/shared/Data/Andong/Roads/CoreOverlap.luau
  - src/shared/Data/Andong/JeonghaRoadOverlay.luau
  - src/shared/Data/Andong/Roads/Gangnam.luau
  - src/shared/Data/Andong/Landuse/Gangnam.luau

출력:
  - src/shared/Data/CadastralGroundData.luau       (지적/공간시설 삼각분할 면 데이터)
  - src/shared/Data/RoadNetwork.luau               (폭원 교정 + 누락/단지도로 통합 + 끝점 스냅)
  - src/shared/Build/Streetscape/Zones.luau        (실측 주차장 + 단지 공터 주차/녹지)
"""

from __future__ import annotations

import json
import math
import os
import re
import shutil
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGIN_LAT, ORIGIN_LON = 36.549777, 128.731262

# 코어 지반 범위 (Builder.luau Ground 4장: X[-440,580], Z[-425,475] 안쪽 여유 5m)
CAD_BOUNDS = (-435.0, -420.0, 575.0, 470.0)
ROAD_BOUNDS = (-415.0, -395.0, 555.0, 445.0)

# 학교 부지 (Blocks.luau school-main + rotationY = 6.5°, 여유 1m)
SCHOOL_OBB = (50.2, 1.2, 110.0, 108.0, 6.5)

UP_PLAN_WIDTHS = {
    "대로1류": 14.0,
    "대로2류": 14.0,
    "중로1류": 14.0,
    "중로2류": 11.0,
    "소로1류": 8.5,
    "소로2류": 7.5,
    "소로3류": 6.0,
}

# ── 좌표 및 기하 유틸 ───────────────────────────────────────────────────────
def to_m(lon: float, lat: float) -> tuple[float, float]:
    e = (lon - ORIGIN_LON) * 111320.0 * math.cos(math.radians(ORIGIN_LAT))
    s = (ORIGIN_LAT - lat) * 110540.0
    return e, s


def poly_area_signed(pts: list[tuple[float, float]]) -> float:
    n = len(pts)
    if n < 3:
        return 0.0
    return sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n)) / 2.0


def poly_bbox(pts: list[tuple[float, float]]) -> tuple[float, float, float, float]:
    xs = [p[0] for p in pts]
    zs = [p[1] for p in pts]
    return min(xs), min(zs), max(xs), max(zs)


def point_in_poly(x: float, z: float, pts: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(pts)
    j = n - 1
    for i in range(n):
        xi, zi = pts[i]
        xj, zj = pts[j]
        if ((zi > z) != (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi):
            inside = not inside
        j = i
    return inside


def dp_open(pts: list[tuple[float, float]], eps: float) -> list[tuple[float, float]]:
    if len(pts) < 3:
        return pts
    a, b = pts[0], pts[-1]
    dx, dz = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dz)
    idx, dmax = 0, -1.0
    for i in range(1, len(pts) - 1):
        px, pz = pts[i]
        if ln > 1e-9:
            d = abs(dz * px - dx * pz + b[0] * a[1] - b[1] * a[0]) / ln
        else:
            d = math.hypot(px - a[0], pz - a[1])
        if d > dmax:
            idx, dmax = i, d
    if dmax > eps:
        return dp_open(pts[: idx + 1], eps)[:-1] + dp_open(pts[idx:], eps)
    return [a, b]


def simplify_ring(pts: list[tuple[float, float]], eps: float) -> list[tuple[float, float]]:
    if len(pts) > 1 and math.hypot(pts[0][0] - pts[-1][0], pts[0][1] - pts[-1][1]) < 1e-4:
        pts = pts[:-1]
    if len(pts) < 4:
        return pts
    j = max(range(len(pts)), key=lambda i: math.hypot(pts[i][0] - pts[0][0], pts[i][1] - pts[0][1]))
    out = dp_open(pts[: j + 1], eps)[:-1] + dp_open(pts[j:] + [pts[0]], eps)[:-1]
    # Remove near-duplicate adjacent vertices
    cleaned: list[tuple[float, float]] = []
    for p in out:
        if not cleaned or math.hypot(p[0] - cleaned[-1][0], p[1] - cleaned[-1][1]) > 0.15:
            cleaned.append(p)
    if len(cleaned) >= 2 and math.hypot(cleaned[0][0] - cleaned[-1][0], cleaned[0][1] - cleaned[-1][1]) <= 0.15:
        cleaned.pop()
    return cleaned


def clip_poly_rect(
    poly: list[tuple[float, float]], rect: tuple[float, float, float, float]
) -> list[tuple[float, float]]:
    """Sutherland-Hodgman polygon clipping against axis-aligned rect (x0, z0, x1, z1)."""
    x0, z0, x1, z1 = rect
    edges = [
        (lambda p: p[0] >= x0, lambda a, b: (x0, a[1] + (b[1] - a[1]) * (x0 - a[0]) / (b[0] - a[0] + 1e-12))),
        (lambda p: p[0] <= x1, lambda a, b: (x1, a[1] + (b[1] - a[1]) * (x1 - a[0]) / (b[0] - a[0] + 1e-12))),
        (lambda p: p[1] >= z0, lambda a, b: (a[0] + (b[0] - a[0]) * (z0 - a[1]) / (b[1] - a[1] + 1e-12), z0)),
        (lambda p: p[1] <= z1, lambda a, b: (a[0] + (b[0] - a[0]) * (z1 - a[1]) / (b[1] - a[1] + 1e-12), z1)),
    ]
    out = list(poly)
    for inside_fn, inter_fn in edges:
        if not out:
            return []
        inp = out
        out = []
        prev = inp[-1]
        prev_in = inside_fn(prev)
        for cur in inp:
            cur_in = inside_fn(cur)
            if cur_in:
                if not prev_in:
                    out.append(inter_fn(prev, cur))
                out.append(cur)
            elif prev_in:
                out.append(inter_fn(prev, cur))
            prev = cur
            prev_in = cur_in
    return out


def clip_segment_rect(
    a: tuple[float, float], b: tuple[float, float], rect: tuple[float, float, float, float]
) -> tuple[tuple[float, float], tuple[float, float]] | None:
    """Liang-Barsky line segment clipping."""
    x0, z0, x1, z1 = rect
    dx, dz = b[0] - a[0], b[1] - a[1]
    t0, t1 = 0.0, 1.0
    for p, q in ((-dx, a[0] - x0), (dx, x1 - a[0]), (-dz, a[1] - z0), (dz, z1 - a[1])):
        if abs(p) < 1e-12:
            if q < 0:
                return None
        else:
            r = q / p
            if p < 0:
                if r > t1:
                    return None
                if r > t0:
                    t0 = r
            else:
                if r < t0:
                    return None
                if r < t1:
                    t1 = r
    return (a[0] + t0 * dx, a[1] + t0 * dz), (a[0] + t1 * dx, a[1] + t1 * dz)


def ear_clip(pts: list[tuple[float, float]]) -> list[tuple[tuple[float, float], tuple[float, float], tuple[float, float]]]:
    """Robust ear-clipping triangulation for a simple polygon."""
    ring = list(pts)
    if len(ring) < 3:
        return []
    if poly_area_signed(ring) < 0:
        ring.reverse()

    def cross(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    def in_tri(p, a, b, c):
        c1 = cross(a, b, p)
        c2 = cross(b, c, p)
        c3 = cross(c, a, p)
        return c1 >= -1e-9 and c2 >= -1e-9 and c3 >= -1e-9

    tris = []
    # Strip collinear/duplicate vertices first
    changed = True
    while changed and len(ring) >= 3:
        changed = False
        n = len(ring)
        for i in range(n):
            a, b, c = ring[(i - 1) % n], ring[i], ring[(i + 1) % n]
            if math.hypot(b[0] - a[0], b[1] - a[1]) < 0.05 or abs(cross(a, b, c)) < 0.02:
                ring.pop(i)
                changed = True
                break

    guard = 0
    max_iter = len(ring) * len(ring) + 50
    while len(ring) > 3 and guard < max_iter:
        guard += 1
        n = len(ring)
        clipped = False
        for i in range(n):
            a, b, c = ring[(i - 1) % n], ring[i], ring[(i + 1) % n]
            if cross(a, b, c) <= 1e-7:
                continue
            ok = True
            for k in range(n):
                if k in ((i - 1) % n, i, (i + 1) % n):
                    continue
                if in_tri(ring[k], a, b, c):
                    ok = False
                    break
            if ok:
                tris.append((a, b, c))
                ring.pop(i)
                clipped = True
                break
        if not clipped:
            # Self-touching / numerical degeneracy fallback: drop least-convex vertex
            best_i = min(range(n), key=lambda i: abs(cross(ring[(i - 1) % n], ring[i], ring[(i + 1) % n])))
            a, b, c = ring[(best_i - 1) % n], ring[best_i], ring[(best_i + 1) % n]
            if abs(cross(a, b, c)) > 1.0:
                tris.append((a, b, c))
            ring.pop(best_i)
    if len(ring) == 3:
        if abs(cross(ring[0], ring[1], ring[2])) > 0.5:
            tris.append((ring[0], ring[1], ring[2]))
    return tris


def obb_corners(cx: float, cz: float, w: float, d: float, rot_deg: float) -> list[tuple[float, float]]:
    """Roblox CFrame.Angles(0, rad(rot), 0) convention: local +X -> (cos, -sin), local +Z -> (sin, cos)."""
    r = math.radians(rot_deg)
    c, s = math.cos(r), math.sin(r)
    hw, hd = w / 2.0, d / 2.0
    out = []
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        lx, lz = sx * hw, sz * hd
        out.append((cx + lx * c + lz * s, cz - lx * s + lz * c))
    return out


def point_in_obb(px: float, pz: float, cx: float, cz: float, w: float, d: float, rot_deg: float, scale: float = 1.0) -> bool:
    r = math.radians(rot_deg)
    c, s = math.cos(r), math.sin(r)
    dx, dz = px - cx, pz - cz
    lx = dx * c - dz * s
    lz = dx * s + dz * c
    return abs(lx) <= (w * 0.5 * scale) and abs(lz) <= (d * 0.5 * scale)


def pt_seg_dist(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> tuple[float, float]:
    dx, dz = bx - ax, bz - az
    l2 = dx * dx + dz * dz
    if l2 < 1e-12:
        return math.hypot(px - ax, pz - az), 0.0
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / l2))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz)), t


def seg_seg_dist(a, b, c, d) -> float:
    """Minimum distance between segment AB and segment CD."""
    # Check intersection
    def ccw(p, q, r):
        return (r[1] - p[1]) * (q[0] - p[0]) > (q[1] - p[1]) * (r[0] - p[0])
    if (ccw(a, c, d) != ccw(b, c, d)) and (ccw(a, b, c) != ccw(a, b, d)):
        return 0.0
    return min(
        pt_seg_dist(a[0], a[1], c[0], c[1], d[0], d[1])[0],
        pt_seg_dist(b[0], b[1], c[0], c[1], d[0], d[1])[0],
        pt_seg_dist(c[0], c[1], a[0], a[1], b[0], b[1])[0],
        pt_seg_dist(d[0], d[1], a[0], a[1], b[0], b[1])[0],
    )


def seg_to_obb_dist(a, b, corners: list[tuple[float, float]]) -> float:
    # Check if endpoint inside polygon
    if point_in_poly(a[0], a[1], corners) or point_in_poly(b[0], b[1], corners):
        return 0.0
    best = 1e9
    for i in range(4):
        d = seg_seg_dist(a, b, corners[i], corners[(i + 1) % 4])
        if d < best:
            best = d
    return best


def obb_overlap(ca, cb) -> bool:
    for poly in (ca, cb):
        for i in range(4):
            x1, z1 = poly[i]
            x2, z2 = poly[(i + 1) % 4]
            ex, ez = x2 - x1, z2 - z1
            ln = math.hypot(ex, ez)
            if ln < 1e-9:
                continue
            ax, az = -ez / ln, ex / ln
            pa = [p[0] * ax + p[1] * az for p in ca]
            pb = [p[0] * ax + p[1] * az for p in cb]
            if max(pa) <= min(pb) + 1e-6 or max(pb) <= min(pa) + 1e-6:
                return False
    return True


def min_rect_obb(pts: list[tuple[float, float]]) -> tuple[float, float, float, float, float]:
    n = len(pts)
    best = None
    for i in range(n):
        x1, z1 = pts[i]
        x2, z2 = pts[(i + 1) % n]
        ang = math.atan2(z2 - z1, x2 - x1)
        c, s = math.cos(ang), math.sin(ang)
        rx = [p[0] * c + p[1] * s for p in pts]
        rz = [-p[0] * s + p[1] * c for p in pts]
        area = (max(rx) - min(rx)) * (max(rz) - min(rz))
        if best is None or area < best[0]:
            mx, mz = (min(rx) + max(rx)) / 2.0, (min(rz) + max(rz)) / 2.0
            cx = mx * c - mz * s
            cz = mx * s + mz * c
            w, d = max(rx) - min(rx), max(rz) - min(rz)
            yaw = -math.degrees(ang)
            best = (area, cx, cz, w, d, yaw)
    assert best is not None
    return best[1:]


def poly_len(pts: list[tuple[float, float]]) -> float:
    return sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))


# ── 데이터 파서 ─────────────────────────────────────────────────────────────
def parse_vworld_blocks(path: str) -> list[dict]:
    txt = open(path, encoding="utf-8").read()
    out = []
    for m in re.finditer(
        r'id = "([^"]+)",\s*name = "([^"]*)",\s*kind = "([^"]+)",.*?rotationY = (-?[\d.]+),\s*params = \{([^}]+)\}',
        txt,
        re.S,
    ):
        rid, name, kind, rot, p = m.groups()
        rec: dict = {"id": rid, "name": name, "kind": kind, "rot": float(rot)}
        for k in ("offsetX", "offsetZ", "width", "depth", "floors"):
            mm = re.search(rf"{k}\s*=\s*(-?[\d.]+)", p)
            if mm:
                rec[k] = float(mm.group(1))
        rec["corners"] = obb_corners(rec["offsetX"], rec["offsetZ"], rec["width"], rec["depth"], rec["rot"])
        xs = [c[0] for c in rec["corners"]]
        zs = [c[1] for c in rec["corners"]]
        rec["bbox"] = (min(xs), min(zs), max(xs), max(zs))
        out.append(rec)
    return out


def parse_road_luau(path: str) -> list[dict]:
    txt = open(path, encoding="utf-8").read()
    roads = []
    pos = 0
    while True:
        idx = txt.find("points", pos)
        if idx < 0:
            break
        start = txt.rfind("\n\t{", 0, idx)
        if start < 0:
            start = max(0, idx - 300)
        ob = txt.find("{", idx)
        depth = 0
        end = ob
        for i in range(ob, len(txt)):
            if txt[i] == "{":
                depth += 1
            elif txt[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        chunk = txt[start : min(len(txt), end + 160)]
        pts = [(float(a), float(b)) for a, b in re.findall(r"\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}", txt[ob : end + 1])]
        nm = re.search(r'name\s*=\s*"([^"]*)"', chunk)
        wm = re.search(r"width\s*=\s*([\d.]+)", chunk)
        cm = re.search(r'class\s*=\s*"([^"]*)"', chunk)
        if len(pts) >= 2 and wm:
            roads.append({
                "name": nm.group(1) if nm else "",
                "width": float(wm.group(1)),
                "class": cm.group(1) if cm else "",
                "points": pts,
                "verified": "verified = true" in chunk,
            })
        pos = end + 1
    return roads


def parse_streets_luau(path: str) -> list[dict]:
    txt = re.sub(r"--[^\n]*", "", open(path, encoding="utf-8").read())  # 주석 속 옛 좌표(x=-11.3 등)를 읽지 않게
    out = []
    for m in re.finditer(r'name\s*=\s*"([^"]+)"(.*?)\}', txt, re.S):
        nm, b = m.groups()
        if "length" not in b or "width" not in b:
            continue
        vert = "vertical = true" in b
        rot = float(re.search(r"rotationY\s*=\s*(-?[\d.]+)", b).group(1))
        length = float(re.search(r"length\s*=\s*(-?[\d.]+)", b).group(1))
        width = float(re.search(r"width\s*=\s*(-?[\d.]+)", b).group(1))
        if vert:
            x = float(re.search(r"\bx\s*=\s*(-?[\d.]+)", b).group(1))
            zc = float(re.search(r"zCenter\s*=\s*(-?[\d.]+)", b).group(1))
            a, c = (x, zc - length / 2), (x, zc + length / 2)
            px, pz = x, zc
        else:
            xc = float(re.search(r"xCenter\s*=\s*(-?[\d.]+)", b).group(1))
            z = float(re.search(r"\bz\s*=\s*(-?[\d.]+)", b).group(1))
            a, c = (xc - length / 2, z), (xc + length / 2, z)
            px, pz = xc, z
        th = math.radians(rot)
        cs, sn = math.cos(th), math.sin(th)
        def rotp(pt):
            dx, dz = pt[0] - px, pt[1] - pz
            return (px + dx * cs + dz * sn, pz - dx * sn + dz * cs)
        out.append({"name": nm, "width": width, "points": [rotp(a), rotp(c)]})
    return out


def parse_parking_landuse(path: str) -> list[tuple[str, list[tuple[float, float]]]]:
    txt = open(path, encoding="utf-8").read()
    res = []
    pos = 0
    while True:
        idx = txt.find('kind = "amenity=parking"', pos)
        if idx < 0:
            break
        p_idx = txt.find("polygon = {", idx)
        ob = txt.find("{", p_idx)
        depth = 0
        end = ob
        for i in range(ob, len(txt)):
            if txt[i] == "{":
                depth += 1
            elif txt[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        pts = [(float(a), float(b)) for a, b in re.findall(r"\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}", txt[ob : end + 1])]
        nm = re.search(r'name = "([^"]*)"', txt[idx:p_idx])
        if len(pts) >= 3:
            xs = [p[0] for p in pts]
            zs = [p[1] for p in pts]
            if max(xs) >= CAD_BOUNDS[0] and min(xs) <= CAD_BOUNDS[2] and max(zs) >= CAD_BOUNDS[1] and min(zs) <= CAD_BOUNDS[3]:
                res.append((nm.group(1) if nm else "공영/부설주차장", pts))
        pos = end + 1
    return res


def extract_polygons(feat: dict) -> list[list[tuple[float, float]]]:
    g = feat.get("geometry", {})
    gt = g.get("type")
    coords = g.get("coordinates", [])
    polys = coords if gt == "MultiPolygon" else ([coords] if gt == "Polygon" else [])
    out = []
    for poly in polys:
        if not poly:
            continue
        pts = [to_m(c[0], c[1]) for c in poly[0]]
        if len(pts) >= 3:
            out.append(pts)
    return out


# ── 1) 지적/도시계획 면 지반 생성 ───────────────────────────────────────────
def build_cadastral_ground(cad: dict, buildings: list[dict]) -> tuple[list[tuple], Counter]:
    layers = cad["layers"]
    parcels = layers["LP_PA_CBND_BUBUN"]
    spaces = layers["LT_C_UPISUQ153"]

    def inside_school(cx: float, cz: float) -> bool:
        return point_in_obb(cx, cz, *SCHOOL_OBB, scale=1.0)

    def inside_any_building(cx: float, cz: float) -> bool:
        for b in buildings:
            x0, z0, x1, z1 = b["bbox"]
            if cx < x0 or cx > x1 or cz < z0 or cz > z1:
                continue
            if point_in_obb(cx, cz, b["offsetX"], b["offsetZ"], b["width"], b["depth"], b["rot"], scale=0.85):
                return True
        return False

    tris_out: list[tuple] = []
    counts: Counter = Counter()

    def process_poly(kind: str, raw_pts: list[tuple[float, float]], eps: float, skip_buildings: bool = False):
        clipped = clip_poly_rect(raw_pts, CAD_BOUNDS)
        if len(clipped) < 3:
            return
        simp = simplify_ring(clipped, eps)
        if len(simp) < 3 or abs(poly_area_signed(simp)) < 2.0:
            return
        for a, b, c in ear_clip(simp):
            area = abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) * 0.5
            if area < 1.0:
                continue
            cx = (a[0] + b[0] + c[0]) / 3.0
            cz = (a[1] + b[1] + c[1]) / 3.0
            if inside_school(cx, cz):
                continue
            if skip_buildings and inside_any_building(cx, cz):
                continue
            tris_out.append((
                kind,
                round(a[0], 1), round(a[1], 1),
                round(b[0], 1), round(b[1], 1),
                round(c[0], 1), round(c[1], 1),
            ))
            counts[kind] += 1

    # 지목별 필지 (farm/forest 는 외곽 대형 폴리곤이므로 1.2m 단순화로 파트 예산 절약)
    for f in parcels:
        jb = (f["properties"].get("jibun") or "").strip()
        if not jb:
            continue
        jimok = jb[-1:]
        for pts in extract_polygons(f):
            if jimok == "도":
                process_poly("road", pts, eps=0.6, skip_buildings=True)
            elif jimok == "공":
                process_poly("park", pts, eps=0.8)
            elif jimok == "임":
                process_poly("forest", pts, eps=1.4)
            elif jimok in ("전", "답"):
                process_poly("farm", pts, eps=1.2)
            elif jimok in ("천", "구"):
                process_poly("water", pts, eps=0.8)

    # 도시계획 공간시설 (어린이공원/근린공원/완충녹지)
    for f in spaces:
        dgm = f["properties"].get("dgm_nm") or ""
        kind = "buffer_green" if "완충녹지" in dgm else "park"
        for pts in extract_polygons(f):
            process_poly(kind, pts, eps=0.8)

    out_path = os.path.join(ROOT, "src", "shared", "Data", "CadastralGroundData.luau")
    lines = [
        "--!strict",
        "-- 연속지적도(LP_PA_CBND_BUBUN) + 도시계획 공간시설(LT_C_UPISUQ153) 삼각분할 지반 데이터.",
        "-- scripts/build_urban_plan_roads.py 자동 생성. 직접 수정 금지.",
        "-- 스키마: { kind, x1, z1, x2, z2, x3, z3 } (미터, +X=동, +Z=남)",
        "",
        "export type Tri = { string | number }",
        "",
        "local CadastralGroundData: { Tri } = {",
    ]
    for k, x1, z1, x2, z2, x3, z3 in tris_out:
        lines.append(f'\t{{ "{k}", {x1:.1f}, {z1:.1f}, {x2:.1f}, {z2:.1f}, {x3:.1f}, {z3:.1f} }},')
    lines.append("}")
    lines.append("")
    lines.append("return CadastralGroundData")
    lines.append("")
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    return tris_out, counts


# ── 2) 도로망 보강 (폭원 교정 + 누락/단지 도로 통합 + 끝점 스냅) ─────────────
def min_dist_to_roads(x: float, z: float, roads: list[dict]) -> float:
    best = 1e9
    for r in roads:
        pts = r["points"]
        for i in range(len(pts) - 1):
            d, _ = pt_seg_dist(x, z, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])
            if d < best:
                best = d
    return best


def min_building_clearance(
    pts: list[tuple[float, float]],
    buildings: list[dict],
    skip_inside: float = 0.0,
) -> float:
    """도로 중심선에서 가장 가까운 건물 OBB/학교까지의 수직 최소 거리(m)."""
    xs = [p[0] for p in pts]
    zs = [p[1] for p in pts]
    rx0, rz0, rx1, rz1 = min(xs) - 18.0, min(zs) - 18.0, max(xs) + 18.0, max(zs) + 18.0
    school_c = obb_corners(*SCHOOL_OBB)
    best = 18.0
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        if math.hypot(b[0] - a[0], b[1] - a[1]) < 0.1:
            continue
        ds = seg_to_obb_dist(a, b, school_c)
        if ds > skip_inside and ds < best:
            best = ds
        for bl in buildings:
            bx0, bz0, bx1, bz1 = bl["bbox"]
            if bx1 < rx0 or bx0 > rx1 or bz1 < rz0 or bz0 > rz1:
                continue
            d = seg_to_obb_dist(a, b, bl["corners"])
            if d <= skip_inside:
                continue
            if d < best:
                best = d
    return best


def seg_hits_building(a: tuple[float, float], b: tuple[float, float], buildings: list[dict], margin: float = 1.2) -> bool:
    for bl in buildings:
        bx0, bz0, bx1, bz1 = bl["bbox"]
        if max(a[0], b[0]) < bx0 - margin or min(a[0], b[0]) > bx1 + margin:
            continue
        if max(a[1], b[1]) < bz0 - margin or min(a[1], b[1]) > bz1 + margin:
            continue
        if seg_to_obb_dist(a, b, bl["corners"]) < margin:
            return True
    if seg_to_obb_dist(a, b, obb_corners(*SCHOOL_OBB)) < margin:
        return True
    return False


def road_center_to_plan_width(pts: list[tuple[float, float]], up_polys: list[tuple[str, float, tuple, list]]) -> float | None:
    votes: Counter = Counter()
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(L / 4.0))
        for k in range(n):
            t = (k + 0.5) / n
            px, pz = a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
            for dgm, pw, bbox, ring in up_polys:
                if px < bbox[0] or px > bbox[2] or pz < bbox[1] or pz > bbox[3]:
                    continue
                if point_in_poly(px, pz, ring):
                    votes[pw] += 1
                    break
    if not votes:
        return None
    # Pick widest class that has >= 25% of votes (avoid single corner tap)
    tot = sum(votes.values())
    for pw, cnt in sorted(votes.items(), reverse=True):
        if cnt / tot >= 0.30 or cnt >= 3:
            return pw
    return votes.most_common(1)[0][0]


def clip_polyline_to_rect(pts: list[tuple[float, float]], rect: tuple[float, float, float, float]) -> list[list[tuple[float, float]]]:
    runs: list[list[tuple[float, float]]] = []
    cur: list[tuple[float, float]] = []
    for i in range(len(pts) - 1):
        seg = clip_segment_rect(pts[i], pts[i + 1], rect)
        if seg is None:
            if len(cur) >= 2:
                runs.append(cur)
            cur = []
            continue
        p0, p1 = seg
        if not cur:
            cur = [p0, p1]
        elif math.hypot(p0[0] - cur[-1][0], p0[1] - cur[-1][1]) < 0.5:
            cur.append(p1)
        else:
            if len(cur) >= 2:
                runs.append(cur)
            cur = [p0, p1]
    if len(cur) >= 2:
        runs.append(cur)
    return runs


def extract_uncovered_runs(
    pts: list[tuple[float, float]],
    existing: list[dict],
    buildings: list[dict],
    thresh: float = 6.5,
    min_len: float = 18.0,
) -> list[list[tuple[float, float]]]:
    """Polyline에서 기존 도로망으로부터 thresh(m) 이상 떨어진 연속 미커버 구간을 추출한다."""
    # Resample every 4m
    samples: list[tuple[float, float]] = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        if L < 0.2:
            continue
        n = max(1, int(math.ceil(L / 4.0)))
        for k in range(n):
            t = k / n
            samples.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
    samples.append(pts[-1])

    school_c = obb_corners(*SCHOOL_OBB)
    runs: list[list[tuple[float, float]]] = []
    cur: list[tuple[float, float]] = []

    def is_uncovered(p: tuple[float, float]) -> bool:
        if point_in_poly(p[0], p[1], school_c):
            return False
        if min_dist_to_roads(p[0], p[1], existing) <= thresh:
            return False
        return True

    for idx, p in enumerate(samples):
        if is_uncovered(p):
            if not cur and idx > 0:
                # Include previous anchor point so the new road connects cleanly without gap
                prev = samples[idx - 1]
                if not point_in_poly(prev[0], prev[1], school_c):
                    cur.append(prev)
            cur.append(p)
        else:
            if cur:
                # Include current anchor point to snap to existing road
                if not point_in_poly(p[0], p[1], school_c):
                    cur.append(p)
                if len(cur) >= 2 and poly_len(cur) >= min_len:
                    runs.append(dp_open(cur, 0.5))
                cur = []
    if cur and len(cur) >= 2 and poly_len(cur) >= min_len:
        runs.append(dp_open(cur, 0.5))

    # Avoid runs slicing straight through buildings
    clean: list[list[tuple[float, float]]] = []
    for run in runs:
        clear = min_building_clearance(run, buildings, skip_inside=0.0)
        if clear < 0.5:
            # Trim only sub-segments that don't pierce buildings
            sub: list[tuple[float, float]] = []
            for i in range(len(run) - 1):
                if not seg_hits_building(run[i], run[i + 1], buildings, margin=0.8):
                    if not sub:
                        sub = [run[i], run[i + 1]]
                    else:
                        sub.append(run[i + 1])
                else:
                    if len(sub) >= 2 and poly_len(sub) >= min_len:
                        clean.append(sub)
                    sub = []
            if len(sub) >= 2 and poly_len(sub) >= min_len:
                clean.append(sub)
        else:
            clean.append(run)
    return clean


def ray_intersect_roads(
    origin: tuple[float, float],
    direction: tuple[float, float],
    roads: list[dict],
    skip_idx: int,
    max_dist: float = 18.0,
) -> tuple[float, tuple[float, float]] | None:
    dx, dz = direction
    ln = math.hypot(dx, dz)
    if ln < 1e-6:
        return None
    dx, dz = dx / ln, dz / ln
    best_t = max_dist + 1.0
    best_pt = None
    for j, r in enumerate(roads):
        if j == skip_idx:
            continue
        pts = r["points"]
        for i in range(len(pts) - 1):
            ax, az = pts[i]
            bx, bz = pts[i + 1]
            ex, ez = bx - ax, bz - az
            den = dx * ez - dz * ex
            if abs(den) < 1e-9:
                continue
            rx, rz = ax - origin[0], az - origin[1]
            t = (rx * ez - rz * ex) / den
            u = (rx * dz - rz * dx) / den
            if 1.5 <= t <= max_dist and -0.05 <= u <= 1.05:
                if t < best_t:
                    best_t = t
                    best_pt = (origin[0] + t * dx, origin[1] + t * dz)
    if best_pt is None:
        return None
    return best_t, best_pt


def build_apartment_internal_roads(buildings: list[dict]) -> list[dict]:
    """현진에버빌 1차·2차 및 석미한아름 단지 내부 순환도로(OBB 무충돌 검증)."""
    candidates = [
        # 현진에버빌 1차 (240-2대): SchoolNorth(강남5길, Z~-70) 진입 → 중앙 남북축 + 남/북/동 순환
        ("현진에버빌1차 중앙진입", 5.5, [(-18.5, -62.5), (-18.5, -80.0), (-21.0, -100.0), (-22.0, -125.0), (-20.0, -155.0), (-22.0, -185.0), (-30.0, -228.0)]),
        ("현진에버빌1차 남측통로", 5.5, [(-106.0, -112.5), (-22.0, -125.0), (88.0, -129.0)]),
        ("현진에버빌1차 서북통로", 5.5, [(-105.0, -175.0), (-75.0, -177.0), (-58.0, -179.0)]),
        ("현진에버빌1차 동북통로", 5.5, [(-22.0, -185.0), (12.0, -175.0), (82.0, -183.0)]),
        ("현진에버빌1차 동측통로", 5.5, [(88.0, -129.0), (82.0, -183.0), (80.0, -246.0)]),
        ("현진에버빌1차 최북통로", 5.5, [(-30.0, -228.0), (42.0, -237.0)]),
        # 석미한아름아파트 (259-1대): SchoolWest(X~-7) 서쪽 진입 → 동 간 통로
        ("석미한아름 내부도로", 5.5, [(-9.5, 48.0), (-95.0, 56.5)]),
        ("석미한아름 중앙통로", 5.0, [(-12.5, -13.5), (-68.0, -8.0), (-74.0, -52.0)]),
        ("석미한아름 서측통로", 5.5, [(-95.0, 56.5), (-87.0, 4.0), (-72.0, -7.5)]),
        # 현진에버빌 2차 (240-1대): 동서 통로
        ("현진에버빌2차 내부도로", 5.5, [(-115.0, -90.0), (-190.0, -83.0), (-254.0, -78.0)]),
        ("현진에버빌2차 북측통로", 5.5, [(-118.0, -162.0), (-198.0, -153.0)]),
        ("현진에버빌2차 서측연결", 5.5, [(-252.0, -40.0), (-254.0, -78.0)]),
    ]
    out = []
    for name, target_w, pts in candidates:
        # Trim/keep segments that clear buildings
        clear_pts: list[tuple[float, float]] = []
        ok_all = True
        for i in range(len(pts) - 1):
            if seg_hits_building(pts[i], pts[i + 1], buildings, margin=1.2):
                ok_all = False
                break
        if ok_all:
            cl = min_building_clearance(pts, buildings, skip_inside=0.0)
            w = round(max(4.0, min(target_w, 2.0 * (cl - 0.6))) * 2.0) / 2.0
            out.append({"name": name, "width": w, "points": pts, "verified": False, "source": "apt_internal"})
        else:
            print(f"  [apt-skip] {name} collides with building OBB")
    return out


def build_road_network(cad: dict, buildings: list[dict], streets: list[dict]) -> tuple[list[dict], dict]:
    bak = os.path.join(ROOT, "data", "tmp", "RoadNetwork.bak.luau")
    cur_path = os.path.join(ROOT, "src", "shared", "Data", "RoadNetwork.luau")
    if not os.path.exists(bak):
        shutil.copy2(cur_path, bak)
    base_roads = parse_road_luau(bak)
    core_overlap = parse_road_luau(os.path.join(ROOT, "src", "shared", "Data", "Andong", "Roads", "CoreOverlap.luau"))
    overlay = parse_road_luau(os.path.join(ROOT, "src", "shared", "Data", "Andong", "JeonghaRoadOverlay.luau"))
    gangnam = parse_road_luau(os.path.join(ROOT, "src", "shared", "Data", "Andong", "Roads", "Gangnam.luau"))

    # Parse LT_C_UPISUQ151 polygons
    up_polys = []
    for f in cad["layers"]["LT_C_UPISUQ151"]:
        dgm = f["properties"].get("dgm_nm") or ""
        pw = UP_PLAN_WIDTHS.get(dgm)
        if not pw:
            continue
        for pts in extract_polygons(f):
            up_polys.append((dgm, pw, poly_bbox(pts), pts))

    # Before metrics
    before_widths = Counter(r["width"] for r in base_roads)
    before_blind = sum(
        1 for b in buildings
        if min_dist_to_roads(b["offsetX"], b["offsetZ"], base_roads + streets) - min(b["width"], b["depth"]) / 2.0 > 15.0
    )

    # A. Existing 115 roads width upgrade using LT_C_UPISUQ151 + OBB clearance
    upgraded_cnt = 0
    out_roads: list[dict] = []
    for r in base_roads:
        pts = r["points"]
        old_w = r["width"]
        plan_w = road_center_to_plan_width(pts, up_polys)
        cl = min_building_clearance(pts, buildings, skip_inside=0.0)
        new_w = old_w
        if plan_w and plan_w > old_w:
            # Clamp strictly so road + sidewalk doesn't invade buildings
            max_safe = 2.0 * max(old_w * 0.5, cl - 0.8)
            cand = math.floor(min(plan_w, max_safe) * 2.0) / 2.0
            if cand > old_w + 0.4:
                new_w = cand
                upgraded_cnt += 1
        out_roads.append({"name": r["name"], "width": new_w, "points": pts, "verified": r["verified"], "source": "base"})

    # B. Missing OSM core roads (CoreOverlap + JeonghaRoadOverlay + Gangnam clipped to core)
    added_osm = 0
    all_candidates = core_overlap + overlay + gangnam
    for cand in all_candidates:
        if cand.get("class") == "track":
            continue
        # Only core-area roads
        for clipped_pts in clip_polyline_to_rect(cand["points"], ROAD_BOUNDS):
            if poly_len(clipped_pts) < 18.0:
                continue
            runs = extract_uncovered_runs(clipped_pts, out_roads + streets, buildings, thresh=6.5, min_len=18.0)
            for run in runs:
                plan_w = road_center_to_plan_width(run, up_polys) or cand["width"]
                cl = min_building_clearance(run, buildings, skip_inside=0.0)
                if cl < 1.8:
                    continue
                w = round(max(4.0, min(plan_w, 2.0 * (cl - 0.6))) * 2.0) / 2.0
                out_roads.append({
                    "name": cand["name"],
                    "width": w,
                    "points": run,
                    "verified": False,
                    "source": "osm_gap",
                })
                added_osm += 1

    # C. Apartment complex internal roads
    apt_roads = build_apartment_internal_roads(buildings)
    out_roads.extend(apt_roads)

    # D. Snap dead-end stubs (1.5m .. 18.0m) to nearby intersecting roads
    snapped_cnt = 0
    all_ref = out_roads + streets
    for i, r in enumerate(out_roads):
        pts = r["points"]
        if len(pts) < 2:
            continue
        for end_idx, nb_idx in ((0, 1), (-1, -2)):
            p = pts[end_idx]
            nb = pts[nb_idx]
            # Check if already touching another road
            already = False
            for j, other in enumerate(all_ref):
                if j == i:
                    continue
                for k in range(len(other["points"]) - 1):
                    d, _ = pt_seg_dist(p[0], p[1], other["points"][k][0], other["points"][k][1], other["points"][k + 1][0], other["points"][k + 1][1])
                    if d <= 2.5:
                        already = True
                        break
                if already:
                    break
            if already:
                continue
            hit = ray_intersect_roads(p, (p[0] - nb[0], p[1] - nb[1]), all_ref, i, max_dist=18.0)
            if hit is not None:
                _, ip = hit
                if not seg_hits_building(p, ip, buildings, margin=1.0):
                    pts[end_idx] = (round(ip[0], 1), round(ip[1], 1))
                    snapped_cnt += 1

    # Write RoadNetwork.luau
    lines = [
        "--!strict",
        "-- 전 구역 도로망 중심선 (로드뷰 실측 + VWorld LT_C_UPISUQ151 폭원 교정 + OSM 코어 누락/단지도로 통합).",
        "-- scripts/build_urban_plan_roads.py 자동 생성. 직접 수정 금지.",
        "-- 원본 백업: data/tmp/RoadNetwork.bak.luau",
        "--",
        "-- points: 중심선 꼭짓점 { x, z } (미터, +X=동, +Z=남).",
        "-- width: 도시계획등급(LT_C_UPISUQ151) + 건물 OBB 여유 클램프 적용 차도 폭.",
        "-- 학교 둘레 8개 도로는 Data/Streets 가 그리므로 여기서 빠진다.",
        "",
        "export type Road = { name: string, width: number, verified: boolean, points: { { number } } }",
        "",
        "local RoadNetwork: { Road } = {",
    ]
    for r in out_roads:
        nm = r["name"].replace('"', '\\"')
        w = r["width"]
        ver = "true" if r["verified"] else "false"
        pts_str = ", ".join(f"{{ {p[0]:.1f}, {p[1]:.1f} }}" for p in r["points"])
        lines.append(f'\t{{ name = "{nm}", width = {w:.1f}, verified = {ver}, points = {{ {pts_str} }} }},')
    lines.append("}")
    lines.append("")
    lines.append("return RoadNetwork")
    lines.append("")
    with open(cur_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

    after_widths = Counter(r["width"] for r in out_roads)
    after_blind = [
        (
            min_dist_to_roads(b["offsetX"], b["offsetZ"], out_roads + streets) - min(b["width"], b["depth"]) / 2.0,
            b["id"], b["name"], b["offsetX"], b["offsetZ"],
        )
        for b in buildings
    ]
    after_blind_15 = sorted([x for x in after_blind if x[0] > 15.0], reverse=True)
    # Count building overlaps (center inside road width)
    overlaps = 0
    for r in out_roads:
        if r["source"] == "base":
            continue
        cl = min_building_clearance(r["points"], buildings, skip_inside=0.0)
        if cl < r["width"] / 2.0 - 0.1:
            overlaps += 1

    stats = {
        "base_count": len(base_roads),
        "after_count": len(out_roads),
        "upgraded_widths": upgraded_cnt,
        "added_osm": added_osm,
        "added_apt": len(apt_roads),
        "snapped_stubs": snapped_cnt,
        "before_widths": dict(sorted(before_widths.items())),
        "after_widths": dict(sorted(after_widths.items())),
        "before_blind_15m": before_blind,
        "after_blind_15m": len(after_blind_15),
        "after_blind_top": after_blind_15[:10],
        "new_road_building_overlaps": overlaps,
    }
    return out_roads, stats


# ── 3) Zones.luau (주차장 + 아파트 단지 녹지/주차 구획) ──────────────────────
def build_zones(buildings: list[dict], roads: list[dict], streets: list[dict]) -> list[dict]:
    zones: list[dict] = []
    landuse_path = os.path.join(ROOT, "src", "shared", "Data", "Andong", "Landuse", "Gangnam.luau")
    all_roads = roads + streets

    def zone_clear(cx: float, cz: float, w: float, d: float, yaw: float, check_roads: bool = True) -> bool:
        zc = obb_corners(cx, cz, w, d, yaw)
        for b in buildings:
            if obb_overlap(zc, b["corners"]):
                return False
        if obb_overlap(zc, obb_corners(*SCHOOL_OBB)):
            return False
        if check_roads:
            for r in all_roads:
                pts = r["points"]
                hw = r["width"] * 0.5 + 0.5
                for i in range(len(pts) - 1):
                    if seg_to_obb_dist(pts[i], pts[i + 1], zc) < hw:
                        return False
        return True

    # 1. OSM amenity=parking (실측 주차장 부지)
    for nm, pts in parse_parking_landuse(landuse_path):
        cx, cz, w, d, yaw = min_rect_obb(pts)
        if w >= 6.0 and d >= 5.0:
            # Shrink slightly to avoid overlapping roads/buildings
            w2, d2 = max(6.0, w - 1.5), max(5.0, d - 1.5)
            zones.append({
                "kind": "parking",
                "center": (round(cx, 1), round(cz, 1)),
                "size": (round(w2, 1), round(d2, 1)),
                "yaw": round(yaw, 1),
                "verified": False,
                "note": nm or "OSM 주차장",
            })

    # 2. 아파트 단지 내 공터 주차장 / 녹지 (건물·도로 OBB 무충돌 검증 후 배치)
    apt_candidates = [
        # 현진에버빌 1차 (동 사이 공터: 도로와 건물 사이 깔끔하게 배치)
        ("parking", 30.0, -114.0, 30.0, 10.0, 6.5, "현진에버빌1차 남측 주차장"),
        ("grass", -62.0, -126.0, 26.0, 10.0, 6.5, "현진에버빌1차 중앙 녹지"),
        ("parking", 28.0, -171.0, 28.0, 10.0, 6.5, "현진에버빌1차 북측 주차장"),
        ("grass", 20.0, -226.0, 26.0, 10.0, 6.5, "현진에버빌1차 북측 조경"),
        ("grass", 60.0, -116.0, 18.0, 10.0, 6.5, "현진에버빌1차 동측 녹지"),
        # 석미한아름
        ("parking", -52.0, 42.0, 28.0, 8.0, 6.5, "석미한아름 남측 주차장"),
        ("grass", -52.0, 60.0, 26.0, 8.0, 6.5, "석미한아름 중앙 녹지"),
        ("grass", -62.0, 5.0, 20.0, 10.0, 6.5, "석미한아름 북측 녹지"),
        # 현진에버빌 2차
        ("parking", -155.0, -104.0, 28.0, 10.0, 6.5, "현진에버빌2차 지상주차장"),
        ("grass", -212.0, -96.0, 20.0, 8.0, 6.5, "현진에버빌2차 중앙 녹지"),
        # 화성드림파크 (300-1대)
        ("grass", 142.0, 186.0, 28.0, 10.0, 6.5, "화성드림파크 중앙 녹지"),
        ("parking", 142.0, 244.0, 28.0, 10.0, 6.5, "화성드림파크 주차장"),
        ("grass", 218.0, 184.0, 26.0, 10.0, 6.5, "화성드림파크 동측 녹지"),
        # 현진에버빌 3차 (299-1대)
        ("grass", -22.0, 168.0, 28.0, 10.0, 6.5, "현진에버빌3차 중앙 녹지"),
        ("parking", -18.0, 218.0, 26.0, 10.0, 6.5, "현진에버빌3차 지상주차장"),
    ]
    for kind, cx, cz, w, d, yaw, note in apt_candidates:
        placed = False
        for oz in (0.0, -4.0, 4.0, -8.0, 8.0):
            for ox in (0.0, -5.0, 5.0):
                for scale in (1.0, 0.85, 0.7):
                    ws, ds = w * scale, d * scale
                    if ws < 8.0 or ds < 6.0:
                        continue
                    if zone_clear(cx + ox, cz + oz, ws, ds, yaw, check_roads=True):
                        zones.append({
                            "kind": kind,
                            "center": (round(cx + ox, 1), round(cz + oz, 1)),
                            "size": (round(ws, 1), round(ds, 1)),
                            "yaw": yaw,
                            "verified": False,
                            "note": note,
                        })
                        placed = True
                        break
                if placed:
                    break
            if placed:
                break
        if not placed:
            print(f"  [zone-skip] {note} ({cx},{cz}) overlaps building or road")

    out_path = os.path.join(ROOT, "src", "shared", "Build", "Streetscape", "Zones.luau")
    lines = [
        "--!strict",
        "-- 지반 구획 데이터(주차장·마당·잔디·흙·광장). OSM amenity=parking + 단지 공터 검증 배치.",
        "-- scripts/build_urban_plan_roads.py 자동 생성.",
        "",
        "export type Zone = {",
        "\tkind: string,",
        "\tcenter: { number },",
        "\tsize: { number },",
        "\tyaw: number?,",
        "\tverified: boolean,",
        "\tnote: string?,",
        "}",
        "",
        "local Zones: { Zone } = {",
    ]
    for z in zones:
        nm = z["note"].replace('"', '\\"')
        lines.append(
            f'\t{{ kind = "{z["kind"]}", center = {{ {z["center"][0]:.1f}, {z["center"][1]:.1f} }}, '
            f'size = {{ {z["size"][0]:.1f}, {z["size"][1]:.1f} }}, yaw = {z["yaw"]:.1f}, '
            f'verified = false, note = "{nm}" }},'
        )
    lines.append("}")
    lines.append("")
    lines.append("return Zones")
    lines.append("")
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    return zones


def main() -> None:
    cad_path = os.path.join(ROOT, "data", "observations", "vworld_cadastral_core.json")
    cad = json.load(open(cad_path, encoding="utf-8"))
    buildings = parse_vworld_blocks(os.path.join(ROOT, "src", "shared", "Data", "VWorldBlocks.luau"))
    streets = parse_streets_luau(os.path.join(ROOT, "src", "shared", "Data", "Streets.luau"))
    streets_jh = parse_streets_luau(os.path.join(ROOT, "src", "shared", "Data", "StreetsJeongha.luau"))

    print("=== 1. Building CadastralGroundData.luau ===")
    tris, cad_counts = build_cadastral_ground(cad, buildings)
    cad_lua_path = os.path.join(ROOT, "src", "shared", "Data", "CadastralGroundData.luau")
    cad_kb = os.path.getsize(cad_lua_path) / 1024.0
    print(f"  triangles={len(tris)}, max_wedges={len(tris)*2}, size={cad_kb:.1f} KB")
    print(f"  by_kind={dict(cad_counts)}")

    print("\n=== 2. Building RoadNetwork.luau ===")
    roads, rstats = build_road_network(cad, buildings, streets + streets_jh)
    print(json.dumps(rstats, ensure_ascii=False, indent=2))

    print("\n=== 3. Building Streetscape/Zones.luau ===")
    zones = build_zones(buildings, roads, streets + streets_jh)
    print(f"  zones={len(zones)} ({Counter(z['kind'] for z in zones)})")


if __name__ == "__main__":
    main()
