#!/usr/bin/env python3
"""andong_fetch.py build 단계: data/andong_raw → src/shared/Data/Andong/**.luau (표준 라이브러리만).

스키마는 기존 VWorldBlocks.luau / RoadNetwork.luau 와 같고, 추가 필드는 레코드 최상위에만 붙인다
(기존 Builder/키트는 모르는 필드를 무시). docs/andong_data.md 참고.
"""
import glob, json, math, os, re, sys, collections
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(__file__))
from andong_fetch import (ROOT, RAW, LAT_MIN, LAT_MAX, LON_MIN, LON_MAX, to_meters)  # noqa: E402

OUT = os.path.join(ROOT, "src", "shared", "Data", "Andong")
STATS = os.path.join(ROOT, "data", "andong_stats.json")

# 기존 VWorldBlocks(406동) 수집 범위 = 코어. 이 안의 건물은 중복 방지로 제외한다.
CORE_LON = (128.7270, 128.7370)
CORE_LAT = (36.5460, 36.5530)
X0, Z1 = to_meters(LON_MIN, LAT_MIN)
X1, Z0 = to_meters(LON_MAX, LAT_MAX)
CX0, CZ1 = to_meters(CORE_LON[0], CORE_LAT[0])
CX1, CZ0 = to_meters(CORE_LON[1], CORE_LAT[1])
MIN_AREA = 25.0  # vworld_import.py 와 동일 (창고·부속 제외)

# 법정동 → (파일명, 구역 그룹, 우선순위)
DONG = {
    "정하동": ("Jeongha", "Gangnam", 1), "정상동": ("Jeongsang", "Gangnam", 1),
    "수상동": ("Susang", "Gangnam", 2), "상아동": ("Sanga", "Gangnam", 3),
    "남부동": ("Nambu", "Wondoshim", 1), "동부동": ("Dongbu", "Wondoshim", 1),
    "서부동": ("Seobu", "Wondoshim", 1), "삼산동": ("Samsan", "Wondoshim", 1),
    "대석동": ("Daeseok", "Wondoshim", 1), "목성동": ("Mokseong", "Wondoshim", 1),
    "운흥동": ("Unheung", "Wondoshim", 1), "신세동": ("Sinse", "Wondoshim", 2),
    "남문동": ("Nammun", "Wondoshim", 1), "동문동": ("Dongmun", "Wondoshim", 2),
    "북문동": ("Bukmun", "Wondoshim", 2), "서부리": ("Seobu", "Wondoshim", 1),
    "법상동": ("Beopsang", "Wondoshim", 1), "법흥동": ("Beopheung", "Downtown", 2),
    "율세동": ("Yulse", "Downtown", 2), "화성동": ("Hwaseong", "Downtown", 2),
    "천리동": ("Cheolli", "Downtown", 2), "안흥동": ("Anheung", "Downtown", 2),
    "옥정동": ("Okjeong", "Downtown", 2), "명륜동": ("Myeongnyun", "Downtown", 2),
    "신안동": ("Sinan", "Downtown", 2), "운안동": ("Unan", "Downtown", 2),
    "금곡동": ("Geumgok", "Outer", 3), "당북동": ("Dangbuk", "Outer", 3),
    "옥야동": ("Okya", "Downtown", 1), "태화동": ("Taehwa", "Outer", 3),
    "평화동": ("Pyeonghwa", "Outer", 3), "안기동": ("Angi", "Outer", 3),
    "광석동": ("Gwangseok", "Outer", 3), "안막동": ("Anmak", "Outer", 3),
    "용상동": ("Yongsang", "Outer", 3),
}
RESIDENTIAL_WORDS = ("아파트", "에버빌", "타운", "빌라", "맨션", "하이츠", "파크", "리버", "주공", "코아루", "자이", "푸르지오", "e편한", "휴먼시아", "오피스텔")


# ── 기하 유틸 ───────────────────────────────────────────────
def area_signed(pts):
    return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts))) / 2


def centroid(pts):
    a = area_signed(pts)
    if abs(a) < 1e-9:
        return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
    cx = cy = 0.0
    for i in range(len(pts)):
        x0, y0 = pts[i]; x1, y1 = pts[(i + 1) % len(pts)]
        f = x0 * y1 - x1 * y0
        cx += (x0 + x1) * f; cy += (y0 + y1) * f
    return (cx / (6 * a), cy / (6 * a))


def hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0: up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def min_rect(h):
    """vworld_import.min_rect 와 같은 규약: (cx, cz, w, d, angle_deg; +X→+Z 방향)."""
    best = None
    n = len(h)
    for i in range(n):
        x1, y1 = h[i]; x2, y2 = h[(i + 1) % n]
        ang = math.atan2(y2 - y1, x2 - x1)
        c, s = math.cos(ang), math.sin(ang)
        rx = [p[0] * c + p[1] * s for p in h]; ry = [-p[0] * s + p[1] * c for p in h]
        a = (max(rx) - min(rx)) * (max(ry) - min(ry))
        if best is None or a < best[0]:
            mx, my = (min(rx) + max(rx)) / 2, (min(ry) + max(ry)) / 2
            best = (a, mx * c - my * s, mx * s + my * c, max(rx) - min(rx), max(ry) - min(ry), math.degrees(ang))
    return best[1:]


def dp(pts, eps):
    if len(pts) < 3:
        return pts
    a, b = pts[0], pts[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1e-9
    idx, dmax = 0, -1
    for i in range(1, len(pts) - 1):
        d = abs(dy * pts[i][0] - dx * pts[i][1] + b[0] * a[1] - b[1] * a[0]) / L if L > 1e-9 else math.dist(pts[i], a)
        if d > dmax: idx, dmax = i, d
    if dmax > eps:
        return dp(pts[: idx + 1], eps)[:-1] + dp(pts[idx:], eps)
    return [a, b]


def simplify_ring(r, eps=0.3):
    if len(r) > 1 and r[0] == r[-1]:
        r = r[:-1]
    if len(r) < 4:
        return r
    # 가장 먼 두 점으로 나눠 단순화
    j = max(range(len(r)), key=lambda i: math.dist(r[0], r[i]))
    out = dp(r[: j + 1], eps)[:-1] + dp(r[j:] + [r[0]], eps)[:-1]
    return out if len(out) >= 3 else r


def clip_poly(poly, x0=None, z0=None, x1=None, z1=None):
    x0 = X0 if x0 is None else x0; x1 = X1 if x1 is None else x1
    z0 = Z0 if z0 is None else z0; z1 = Z1 if z1 is None else z1
    def clip(pts, inside, inter):
        out = []
        for i in range(len(pts)):
            cur, prev = pts[i], pts[i - 1]
            if inside(cur):
                if not inside(prev): out.append(inter(prev, cur))
                out.append(cur)
            elif inside(prev):
                out.append(inter(prev, cur))
        return out
    def ix(xv):
        return lambda p, q: (xv, p[1] + (q[1] - p[1]) * (xv - p[0]) / (q[0] - p[0]))
    def iz(zv):
        return lambda p, q: (p[0] + (q[0] - p[0]) * (zv - p[1]) / (q[1] - p[1]), zv)
    pts = poly
    for ins, it in ((lambda p: p[0] >= x0, ix(x0)), (lambda p: p[0] <= x1, ix(x1)), (lambda p: p[1] >= z0, iz(z0)), (lambda p: p[1] <= z1, iz(z1))):
        if not pts: break
        pts = clip(pts, ins, it)
    return pts


def inside_bbox(p):
    return X0 <= p[0] <= X1 and Z0 <= p[1] <= Z1


def clip_line(pts):
    """폴리라인을 bbox 로 잘라 조각 리스트 반환 (Liang–Barsky)."""
    pieces, cur = [], []
    for i in range(len(pts) - 1):
        (ax, az), (bx, bz) = pts[i], pts[i + 1]
        dx, dz = bx - ax, bz - az
        t0, t1, ok = 0.0, 1.0, True
        for p, q in ((-dx, ax - X0), (dx, X1 - ax), (-dz, az - Z0), (dz, Z1 - az)):
            if p == 0:
                if q < 0: ok = False; break
            else:
                t = q / p
                if p < 0: t0 = max(t0, t)
                else: t1 = min(t1, t)
        if not ok or t0 > t1:
            if cur: pieces.append(cur); cur = []
            continue
        A = (ax + t0 * dx, az + t0 * dz); B = (ax + t1 * dx, az + t1 * dz)
        if not cur: cur = [A]
        cur.append(B)
        if t1 < 1.0:
            pieces.append(cur); cur = []
    if cur: pieces.append(cur)
    return [p for p in pieces if len(p) >= 2]


def pip(pt, ring):
    x, y = pt; c = False
    for i in range(len(ring)):
        x0, y0 = ring[i - 1]; x1, y1 = ring[i]
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            c = not c
    return c


def line_len(pts):
    return sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1))


# ── Luau 출력 ───────────────────────────────────────────────
def lstr(s):
    s = str(s).replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ")
    return f'"{s}"'


def lval(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int,)): return str(v)
    if isinstance(v, float): return f"{v:.1f}" if abs(v - round(v, 1)) < 1e-9 or True else str(v)
    if isinstance(v, str): return lstr(v)
    if v is None: return "nil"
    if isinstance(v, (list, tuple)):
        if v and all(isinstance(e, (list, tuple)) and len(e) == 2 and all(isinstance(q, (int, float)) for q in e) for e in v):
            return "{ " + ", ".join(f"{{ {e[0]:.1f}, {e[1]:.1f} }}" for e in v) + " }"
        return "{ " + ", ".join(lval(e) for e in v) + " }"
    if isinstance(v, dict):
        items = []
        for k, e in v.items():
            if e is None: continue
            key = k if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k) else f"[{lstr(k)}]"
            items.append(f"{key} = {lval(e)}")
        return "{ " + ", ".join(items) + " }"
    raise TypeError(type(v))


def write_module(rel, header, records, type_decl=None, name="Data"):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n")
        for line in header:
            f.write(f"-- {line}\n")
        f.write("-- 자동 생성: scripts/andong_fetch.py build. 직접 수정 금지, 재생성으로 갱신.\n")
        f.write("-- 데이터: © OpenStreetMap contributors (ODbL 1.0), VWorld 국가공간정보(건물). docs/andong_data.md\n\n")
        if type_decl:
            f.write(type_decl + "\n\n")
        f.write(f"local {name} = {{\n")
        for r in records:
            f.write("\t" + lval(r) + ",\n")
        f.write("}\n\nreturn " + name + "\n")
    return os.path.getsize(path)


# ── 원본 로드 ───────────────────────────────────────────────
def load_osm():
    nodes, ways, rels = {}, {}, {}
    files = glob.glob(os.path.join(RAW, "osm", "*.osm")) + glob.glob(os.path.join(RAW, "osm_rel", "*.osm"))
    for p in files:
        t = ET.parse(p).getroot()
        for n in t.iter("node"):
            nodes[n.get("id")] = (float(n.get("lon")), float(n.get("lat")), {x.get("k"): x.get("v") for x in n.findall("tag")})
        for w in t.iter("way"):
            ways[w.get("id")] = ([x.get("ref") for x in w.findall("nd")], {x.get("k"): x.get("v") for x in w.findall("tag")})
        for r in t.iter("relation"):
            rels[r.get("id")] = ([(m.get("type"), m.get("ref"), m.get("role")) for m in r.findall("member")], {x.get("k"): x.get("v") for x in r.findall("tag")})
    return nodes, ways, rels


def way_pts(ways, nodes, wid):
    nd, _ = ways[wid]
    out = []
    for r in nd:
        if r in nodes:
            out.append(to_meters(nodes[r][0], nodes[r][1]))
    return out


def assemble_rings(segs):
    """멤버 웨이 조각을 끝점으로 이어 닫힌 고리로 만든다."""
    segs = [list(s) for s in segs if len(s) >= 2]
    rings = []
    while segs:
        cur = segs.pop(0)
        changed = True
        while changed and math.dist(cur[0], cur[-1]) > 0.01:
            changed = False
            for i, s in enumerate(segs):
                if math.dist(cur[-1], s[0]) < 0.01: cur += s[1:]
                elif math.dist(cur[-1], s[-1]) < 0.01: cur += s[::-1][1:]
                elif math.dist(cur[0], s[-1]) < 0.01: cur = s[:-1] + cur
                elif math.dist(cur[0], s[0]) < 0.01: cur = s[::-1][:-1] + cur
                else: continue
                segs.pop(i); changed = True; break
        rings.append((cur, math.dist(cur[0], cur[-1]) <= 0.01))
    return rings


# ── 구역 판정 (도로·토지이용용): 가장 가까운 건물의 법정동 ─────────
class DongIndex:
    def __init__(self, pts):
        self.cell = 100.0
        self.g = collections.defaultdict(list)
        for x, z, d in pts:
            self.g[(int(x // self.cell), int(z // self.cell))].append((x, z, d))

    def lookup(self, x, z, maxr=3):
        cx, cz = int(x // self.cell), int(z // self.cell)
        best = None
        for r in range(maxr + 1):
            for i in range(cx - r, cx + r + 1):
                for j in range(cz - r, cz + r + 1):
                    for (px, pz, d) in self.g.get((i, j), ()):
                        dd = (px - x) ** 2 + (pz - z) ** 2
                        if best is None or dd < best[0]: best = (dd, d)
            if best: return best[1]
        return None


def group_of(dong):
    return DONG.get(dong, ("Misc", "Outer", 3))


# ── 건물 ───────────────────────────────────────────────────
LEVEL_EST = [  # (OSM building 값, 기본 층수)
    ("apartments", 15), ("dormitory", 5), ("hotel", 6), ("hospital", 5), ("office", 4),
    ("commercial", 3), ("retail", 2), ("school", 4), ("university", 4), ("church", 2),
    ("house", 1), ("detached", 1), ("residential", 2), ("industrial", 1), ("warehouse", 1),
    ("shed", 1), ("garage", 1), ("temple", 1), ("disused_station", 1), ("train_station", 1),
]


def estimate_floors(area, osm_bt):
    for k, v in LEVEL_EST:
        if osm_bt == k: return v, f"osm-type:{k}"
    if area >= 500: return 3, "area>=500"
    if area >= 150: return 2, "area>=150"
    return (2 if area >= 60 else 1), "area(vworld_import 규칙)"


def build_buildings(nodes, ways, stats):
    feats = {}
    for p in glob.glob(os.path.join(RAW, "vworld", "*.json")):
        for f in json.load(open(p, encoding="utf-8")):
            feats[f["id"]] = f
    # OSM 건물·POI (보강용)
    osm_b = []
    for wid, (nd, t) in ways.items():
        if "building" in t:
            pts = way_pts(ways, nodes, wid)
            if len(pts) >= 3:
                osm_b.append((centroid(pts), t, wid))
    pois = []
    for nid, (lo, la, t) in nodes.items():
        if "name" in t and any(k in t for k in ("shop", "amenity", "tourism", "office", "craft", "leisure", "healthcare", "historic")):
            pois.append((to_meters(lo, la), t, nid))
    gi = collections.defaultdict(list)
    for item in osm_b: gi[(int(item[0][0] // 50), int(item[0][1] // 50), "b")].append(item)
    for item in pois: gi[(int(item[0][0] // 50), int(item[0][1] // 50), "p")].append(item)

    out = collections.defaultdict(list)
    seen_sn = set()
    c = collections.Counter()
    for fid, f in sorted(feats.items()):
        p = f["properties"]
        geom = f["geometry"]
        polys = geom["coordinates"] if geom["type"] == "MultiPolygon" else [geom["coordinates"]]
        ring_ll = max((poly[0] for poly in polys), key=len)
        pts = [to_meters(lo, la) for lo, la in ring_ll]
        if pts and pts[0] == pts[-1]: pts = pts[:-1]
        if len(pts) < 3: c["degenerate"] += 1; continue
        area = abs(area_signed(pts))
        cx, cz = centroid(pts)
        if not inside_bbox((cx, cz)): c["outside_bbox"] += 1; continue
        if CX0 <= cx <= CX1 and CZ0 <= cz <= CZ1: c["core_skip"] += 1; continue
        if area < MIN_AREA: c["small_skip"] += 1; continue
        sn = p.get("bd_mgt_sn") or fid
        key = (sn, round(cx, 1), round(cz, 1))
        if key in seen_sn: c["dup"] += 1; continue
        seen_sn.add(key)
        mx, mz, w, d, ang = min_rect(hull(pts))
        if d > w: w, d = d, w; ang += 90.0
        ang = ((ang + 90.0) % 180.0) - 90.0
        rot = -round(ang, 1)
        if abs(rot) < 2.0: rot = 0.0
        # OSM 보강
        cell = (int(cx // 50), int(cz // 50))
        near = lambda kind: [it for i in (-1, 0, 1) for j in (-1, 0, 1) for it in gi.get((cell[0] + i, cell[1] + j, kind), ())]
        osm_t, osm_id = None, None
        for (oc, t, wid) in near("b"):
            if pip(oc, pts): osm_t, osm_id = t, wid; break
        poi_names = []
        for (pc, t, nid) in near("p"):
            if pip(pc, pts):
                poi_names.append((t.get("name"), t.get("shop") or t.get("amenity") or t.get("tourism") or t.get("office") or t.get("leisure") or ""))
        try:
            floors = int(str(p.get("gro_flo_co") or "0"))
        except ValueError:
            floors = 0
        lsrc = "vworld"
        if floors <= 0:
            lv = (osm_t or {}).get("building:levels")
            if lv and re.match(r"^\d+$", lv):
                floors, lsrc = int(lv), "osm"
            else:
                floors, lsrc = estimate_floors(area, (osm_t or {}).get("building"))
                lsrc = "estimate:" + lsrc
                c["levels_estimated"] += 1
        c["levels_" + lsrc.split(":")[0]] += 1
        buld_nm = (p.get("buld_nm") or "").strip()
        rd = f"{p.get('rd_nm') or ''} {p.get('buld_no') or ''}".strip()
        osm_name = (osm_t or {}).get("name")
        label = buld_nm or osm_name or rd
        resid = any(wd in label for wd in RESIDENTIAL_WORDS) or (osm_t or {}).get("building") == "apartments"
        dong = p.get("gu") or "?"
        fname, group, prio = group_of(dong)
        sign = poi_names[0][0] if poi_names else (buld_nm or osm_name or "")
        if floors >= 6 or area >= 900 or (resid and floors >= 4):
            kind = "apartment"
            params = {"offsetX": round(mx, 1), "offsetZ": round(mz, 1), "width": round(w, 1), "depth": round(d, 1),
                      "floors": floors, "floorHeight": 3.0, "unitsPerFloor": max(1, round(w / 14.0)),
                      "number": p.get("buld_no") or "", "palette": "gray"}
        else:
            kind = "shophouse"
            params = {"offsetX": round(mx, 1), "offsetZ": round(mz, 1), "width": round(w, 1), "depth": round(d, 1),
                      "floors": min(floors, 5), "floorHeight": 3.4, "columns": max(2, round(w / 3.5)),
                      "facing": "south", "signText": sign}
        c["kind_" + kind] += 1
        tail = str(sn)[-6:]
        rec = {
            "id": f"ad-{fname[:4].lower()}-{len(out[fname]) + 1:04d}-{tail}",
            "name": label, "kind": kind, "verified": False, "source": "vworld",
            "rotationY": rot, "params": params,
            "dong": dong, "district": group, "priority": prio,
            "address": rd, "floorsActual": floors, "levelsSource": lsrc,
            "area": round(area, 1),
            "use": (osm_t or {}).get("building"),
            "osmId": osm_id,
            "pois": [n for n, _ in poi_names][:6] or None,
            "poiTypes": [t for _, t in poi_names][:6] or None,
            "footprint": [(round(x, 1), round(z, 1)) for x, z in simplify_ring(pts, 0.3)],
        }
        out[fname].append(rec)
    stats["buildings"] = dict(c)
    return out


# ── 도로·철도·보행로 ───────────────────────────────────────
WIDTH_BY_CLASS = {
    "motorway": 14.0, "trunk": 14.0, "primary": 12.0, "secondary": 10.0, "tertiary": 8.0,
    "unclassified": 6.0, "residential": 6.0, "living_street": 4.5, "service": 4.0, "track": 3.0,
    "road": 6.0,
}
FOOT = {"footway", "path", "steps", "pedestrian", "cycleway", "bridleway", "corridor"}


def road_width(t):
    hw = t.get("highway", "")
    base = hw.replace("_link", "")
    w = t.get("width") or t.get("est_width")
    if w:
        try: return float(re.sub(r"[^0-9.]", "", w)), "osm-width"
        except ValueError: pass
    if t.get("lanes", "").isdigit():
        return max(3.0, int(t["lanes"]) * 3.25), "osm-lanes*3.25"
    if hw.endswith("_link"): return 6.0, "class-default"
    if base in FOOT: return (2.0 if base != "pedestrian" else 6.0), "class-default"
    return WIDTH_BY_CLASS.get(base, 5.0), "class-default"


def build_roads(nodes, ways, didx, stats):
    roads = collections.defaultdict(list); paths = []; rails = []; c = collections.Counter()
    for wid, (nd, t) in sorted(ways.items(), key=lambda kv: int(kv[0])):
        if "highway" in t:
            hw = t["highway"]
            if hw in ("construction", "proposed", "platform", "bus_stop", "elevator"): continue
            pts = way_pts(ways, nodes, wid)
            for piece in clip_line(pts):
                piece = dp(piece, 0.5)
                if line_len(piece) < 2: continue
                w, wsrc = road_width(t)
                mid = piece[len(piece) // 2]
                core = all(CX0 <= x <= CX1 and CZ0 <= z <= CZ1 for x, z in piece)
                dong = didx.lookup(*mid) or "?"
                rec = {
                    "name": t.get("name") or "", "width": round(w, 1), "verified": False,
                    "points": [(round(x, 1), round(z, 1)) for x, z in piece],
                    "class": hw, "lanes": int(t["lanes"]) if t.get("lanes", "").isdigit() else None,
                    "oneway": t.get("oneway") == "yes" or None, "bridge": t.get("bridge") not in (None, "no") or None,
                    "bridgeName": t.get("bridge:name"), "tunnel": t.get("tunnel") not in (None, "no") or None,
                    "layer": int(t["layer"]) if re.match(r"^-?\d+$", t.get("layer", "")) else None,
                    "surface": t.get("surface"), "widthSource": wsrc, "osmId": int(wid),
                    "inCore": core or None, "dong": dong,
                }
                c["len_" + hw] += line_len(piece)
                if hw in FOOT: paths.append(rec); c["paths"] += 1
                elif core: roads["CoreOverlap"].append(rec); c["core_overlap"] += 1
                elif rec["bridge"]: roads["Bridges"].append(rec); c["roads"] += 1
                else: roads[group_of(dong)[1]].append(rec); c["roads"] += 1
        elif "railway" in t and t["railway"] in ("rail", "abandoned", "disused", "razed", "light_rail", "platform"):
            pts = way_pts(ways, nodes, wid)
            for piece in clip_line(pts):
                piece = dp(piece, 0.5)
                rails.append({"name": t.get("name") or "", "kind": t["railway"], "verified": False,
                              "bridge": t.get("bridge") not in (None, "no") or None,
                              "points": [(round(x, 1), round(z, 1)) for x, z in piece], "osmId": int(wid)})
                c["rail_" + t["railway"]] += 1
    stats["roads"] = {k: (round(v) if isinstance(v, float) else v) for k, v in c.items()}
    return roads, paths, rails


# ── 면 데이터: 토지이용·수역 ─────────────────────────────────
def area_class(t):
    for k in ("landuse", "leisure", "natural", "amenity"):
        v = t.get(k)
        if not v: continue
        if k == "natural" and v in ("water",): return "water", v
        if k == "amenity" and v not in ("parking", "school", "university", "college", "hospital", "marketplace", "place_of_worship", "kindergarten", "townhall", "courthouse"): continue
        if k == "natural" and v not in ("wood", "scrub", "grassland", "heath", "sand", "bare_rock", "wetland", "beach", "shingle"): continue
        return "landuse", f"{k}={v}"
    if t.get("waterway") == "riverbank": return "water", "riverbank"
    return None, None


def polys_from(nodes, ways, rels):
    """(구분, 태그, 고리 리스트, 이름, osm id) 목록."""
    out = []
    used_ways = set()
    for rid, (mem, t) in rels.items():
        if t.get("type") != "multipolygon": continue
        cls, tag = area_class(t)
        if not cls: continue
        outer = [way_pts(ways, nodes, ref) for (ty, ref, role) in mem if ty == "way" and role in ("outer", "") and ref in ways]
        inner = [way_pts(ways, nodes, ref) for (ty, ref, role) in mem if ty == "way" and role == "inner" and ref in ways]
        rings = [(r, True) for r, closed in assemble_rings(outer) if closed]
        holes = [r for r, closed in assemble_rings(inner) if closed]
        if not rings:
            # 미완성(멤버가 범위 밖): 열린 조각도 bbox 로 잘라 근사
            rings = [(r, False) for r, _ in assemble_rings(outer)]
        out.append((cls, tag, rings, holes, t.get("name"), "r" + rid))
    for wid, (nd, t) in ways.items():
        if "building" in t or "highway" in t: continue
        cls, tag = area_class(t)
        if not cls: continue
        if len(nd) < 4 or nd[0] != nd[-1]: continue
        out.append((cls, tag, [(way_pts(ways, nodes, wid), True)], [], t.get("name"), "w" + wid))
    return out


def build_areas(nodes, ways, rels, didx, stats):
    land = collections.defaultdict(list); water = []; c = collections.Counter()
    for cls, tag, rings, holes, name, oid in polys_from(nodes, ways, rels):
        for ring, closed in rings:
            pts = ring[:-1] if ring and ring[0] == ring[-1] else ring
            cp = clip_poly(pts)
            if len(cp) < 3: continue
            cp = simplify_ring(cp, 0.8 if cls == "water" else 0.5)
            a = abs(area_signed(cp))
            if a < 20: continue
            cx, cz = centroid(cp)
            hs = []
            for h in holes:
                hp = clip_poly(h[:-1] if h[0] == h[-1] else h)
                if len(hp) >= 3 and pip(centroid(hp), cp): hs.append([(round(x, 1), round(z, 1)) for x, z in simplify_ring(hp, 0.8)])
            rec = {"kind": tag, "name": name or "", "verified": False, "area": round(a),
                   "polygon": [(round(x, 1), round(z, 1)) for x, z in cp], "holes": hs or None,
                   "closedSource": closed, "osmId": oid}
            if cls == "water":
                water.append(rec); c["water_polys"] += 1; c["water_m2"] += a
            else:
                dong = didx.lookup(cx, cz) or "?"
                rec["dong"] = dong
                land[group_of(dong)[1]].append(rec); c["landuse_" + tag] += 1
    # 하천 중심선
    lines = []
    for wid, (nd, t) in ways.items():
        if t.get("waterway") in ("river", "stream", "canal", "drain", "ditch", "dam", "weir"):
            for piece in clip_line(way_pts(ways, nodes, wid)):
                piece = dp(piece, 1.0)
                lines.append({"kind": "waterway=" + t["waterway"], "name": t.get("name") or "", "verified": False,
                              "width": float(re.sub(r"[^0-9.]", "", t["width"])) if t.get("width") and re.sub(r"[^0-9.]", "", t["width"]) else None,
                              "points": [(round(x, 1), round(z, 1)) for x, z in piece], "osmId": int(wid)})
                c["waterway_" + t["waterway"]] += 1
    stats["areas"] = {k: (round(v) if isinstance(v, float) else v) for k, v in c.items()}
    return land, water, lines


# ── 랜드마크·수목 ───────────────────────────────────────────
KEY_LANDMARKS = [  # (표시명, OSM 이름 검색어, 비고)
    ("옛 안동역 (폐역)", "안동역(폐역)", "2020-12 송현동 이전, 역사 건물 잔존"),
    ("웅부공원", "웅부공원", "옛 안동부 관아 터"),
    ("안동교회", "안동교회", ""),
    ("안동중앙신시장", "안동중앙 신시장", ""),
    ("안동구시장 (공영주차장 기준)", "구시장공영주차장", "OSM에 시장 폴리곤 없음 → 주차장으로 위치 근사"),
    ("음식의길", "음식의길", ""),
    ("임청각", "임청각", "보물, 법흥동"),
    ("안동수산시장", "안동수산시장", ""),
]


def build_landmarks(nodes, ways, rels, didx, stats):
    lm = []; trees = []
    named_ways = collections.defaultdict(list)
    for wid, (nd, t) in ways.items():
        if t.get("name"): named_ways[t["name"]].append((wid, t))
    for label, q, note in KEY_LANDMARKS:
        hit = None
        for wid, t in named_ways.get(q, []):
            pts = way_pts(ways, nodes, wid)
            if pts: hit = (centroid(pts) if nd_closed(ways, wid) else pts[len(pts) // 2], "w" + wid, t); break
        if not hit:
            for nid, (lo, la, t) in nodes.items():
                if t.get("name") == q: hit = (to_meters(lo, la), "n" + nid, t); break
        if not hit:
            for rid, (m, t) in rels.items():
                if t.get("name") == q:
                    pts = [p for (ty, ref, role) in m if ty == "way" and ref in ways for p in way_pts(ways, nodes, ref)]
                    if pts: hit = (centroid(hull(pts)), "r" + rid, t); break
        if hit:
            (x, z), oid, t = hit
            lm.append({"name": label, "category": "key", "x": round(x, 1), "z": round(z, 1), "verified": False,
                       "osmName": q, "osmId": oid, "note": note, "dong": didx.lookup(x, z) or "?", "priority": 1})
        else:
            lm.append({"name": label, "category": "key", "x": None, "z": None, "verified": False, "osmName": q, "note": "OSM 미수록 — 로드뷰/위성으로 위치 확정 필요", "priority": 1})
    # 다리 (이름 있는 교량 웨이)
    seen = set()
    for wid, (nd, t) in ways.items():
        if t.get("bridge") not in (None, "no") and t.get("highway") and (t.get("bridge:name") or t.get("name")):
            pts = way_pts(ways, nodes, wid)
            if not pts or not any(inside_bbox(p) for p in pts) or line_len(pts) < 40: continue
            key = t.get("bridge:name") or t["name"]
            if key in seen: continue
            seen.add(key)
            x, z = pts[len(pts) // 2]
            lm.append({"name": key, "category": "bridge", "x": round(x, 1), "z": round(z, 1), "verified": False,
                       "osmName": key, "osmId": "w" + wid, "length": round(line_len(pts)), "class": t.get("highway"), "priority": 1})
    # 일반 POI
    for nid, (lo, la, t) in sorted(nodes.items(), key=lambda kv: int(kv[0])):
        if not t.get("name"): continue
        cat = t.get("amenity") or t.get("tourism") or t.get("historic") or t.get("shop") or t.get("leisure") or t.get("office") or t.get("railway") or t.get("public_transport") or t.get("healthcare")
        if not cat: continue
        x, z = to_meters(lo, la)
        if not inside_bbox((x, z)): continue
        lm.append({"name": t["name"], "category": cat, "x": round(x, 1), "z": round(z, 1), "verified": False,
                   "osmId": "n" + nid, "dong": didx.lookup(x, z) or "?", "priority": 3})
    for nid, (lo, la, t) in nodes.items():
        if t.get("natural") == "tree":
            x, z = to_meters(lo, la)
            if inside_bbox((x, z)): trees.append({"x": round(x, 1), "z": round(z, 1), "species": t.get("species:ko") or t.get("species") or t.get("genus"), "verified": False, "osmId": int(nid)})
    rows = []
    for wid, (nd, t) in ways.items():
        if t.get("natural") == "tree_row":
            for piece in clip_line(way_pts(ways, nodes, wid)):
                rows.append({"points": [(round(x, 1), round(z, 1)) for x, z in piece], "spacing": 8.0, "verified": False, "osmId": int(wid)})
    stats["landmarks"] = {"key_found": sum(1 for l in lm if l["category"] == "key" and l["x"] is not None), "key_total": len(KEY_LANDMARKS),
                          "bridges": sum(1 for l in lm if l["category"] == "bridge"), "pois": sum(1 for l in lm if l["priority"] == 3),
                          "trees": len(trees), "tree_rows": len(rows)}
    return lm, trees, rows


def nd_closed(ways, wid):
    nd = ways[wid][0]
    return len(nd) >= 4 and nd[0] == nd[-1]


# ── 메인 ───────────────────────────────────────────────────
def main():
    stats = {"bboxWgs84": [LON_MIN, LAT_MIN, LON_MAX, LAT_MAX],
             "bboxLocal": {"x": [round(X0), round(X1)], "z": [round(Z0), round(Z1)]},
             "coreLocal": {"x": [round(CX0), round(CX1)], "z": [round(CZ0), round(CZ1)]}}
    nodes, ways, rels = load_osm()
    bld = build_buildings(nodes, ways, stats)
    didx = DongIndex([(r["params"]["offsetX"], r["params"]["offsetZ"], r["dong"]) for recs in bld.values() for r in recs])
    roads, paths, rails = build_roads(nodes, ways, didx, stats)
    land, water, wlines = build_areas(nodes, ways, rels, didx, stats)
    lm, trees, rows = build_landmarks(nodes, ways, rels, didx, stats)

    if os.path.isdir(OUT):
        for p in glob.glob(os.path.join(OUT, "**", "*.luau"), recursive=True): os.remove(p)
    sizes = {}
    hdr_b = ["안동 원도심·강남동 확장 건물 (VWorld LT_C_SPBD 폴리곤 → VWorldBlocks 와 같은 스키마).",
             "좌표: 원점 Config.OriginLatLon, +X=동, +Z=남, 미터. rotationY 규약은 vworld_import.py 와 동일.",
             "footprint 는 실제 외곽선(로컬 미터, 0.3m 단순화). 코어(기존 VWorldBlocks 범위)는 제외됨."]
    index = []
    for fname, recs in sorted(bld.items()):
        dong = recs[0]["dong"]; grp = recs[0]["district"]; prio = recs[0]["priority"]
        sizes[f"Buildings/{fname}.luau"] = write_module(f"Buildings/{fname}.luau", hdr_b + [f"법정동: {dong} · 구역: {grp} · 우선순위 {prio} · {len(recs)}동"], recs, name="Buildings")
        index.append((fname, dong, grp, prio, len(recs)))
    with open(os.path.join(OUT, "Buildings", "init.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- 안동 확장 건물 색인. 자식 모듈 = 법정동 단위 청크. 자동 생성(scripts/andong_fetch.py).\n")
        f.write("-- © OpenStreetMap contributors (ODbL) · VWorld. 사용: Buildings.load(\"Nambu\") 또는 Buildings.loadDistrict(\"Wondoshim\")\n\n")
        f.write("local Buildings = {}\n\nBuildings.chunks = {\n")
        for fname, dong, grp, prio, n in sorted(index, key=lambda t: (t[3], t[2], t[0])):
            f.write(f'\t{{ module = "{fname}", dong = "{dong}", district = "{grp}", priority = {prio}, count = {n} }},\n')
        f.write("}\n\nfunction Buildings.load(name: string): { any }\n\tlocal m = script:FindFirstChild(name)\n\tassert(m and m:IsA(\"ModuleScript\"), \"no chunk \" .. name)\n\treturn (require :: any)(m)\nend\n\n")
        f.write("function Buildings.loadDistrict(district: string): { any }\n\tlocal out = {}\n\tfor _, c in Buildings.chunks do\n\t\tif c.district == district then\n\t\t\tfor _, r in Buildings.load(c.module) do\n\t\t\t\ttable.insert(out, r)\n\t\t\tend\n\t\tend\n\tend\n\treturn out\nend\n\nreturn Buildings\n")
    hdr_r = ["안동 확장 도로 중심선 (OSM highway). RoadNetwork.luau 와 같은 Road 스키마 + 추가 필드.",
             "width = 차도 폭 추정치(widthSource 참고). 좌표 +X=동, +Z=남, 미터."]
    rtype = "export type Road = { name: string, width: number, verified: boolean, points: { { number } }, class: string?, lanes: number?, oneway: boolean?, bridge: boolean?, bridgeName: string?, tunnel: boolean?, layer: number?, surface: string?, widthSource: string?, osmId: number?, inCore: boolean?, dong: string? }"
    for grp, recs in sorted(roads.items()):
        note = "기존 RoadNetwork/Streets 범위(코어) 안 도로 — 기본 배선 금지, 대조용." if grp == "CoreOverlap" else ""
        sizes[f"Roads/{grp}.luau"] = write_module(f"Roads/{grp}.luau", hdr_r + [f"구역: {grp} · {len(recs)}개 구간", note], recs, rtype.replace("export type", "type"), name="Roads")
    sizes["Roads/Paths.luau"] = write_module("Roads/Paths.luau", ["보행로·계단·자전거길 (OSM footway/path/steps/pedestrian/cycleway). 아스팔트 키트로 깔지 말 것."], paths, name="Paths")
    sizes["Roads/Railways.luau"] = write_module("Roads/Railways.luau", ["철도 (OSM railway). 옛 중앙선(2020 이설) 폐선 구간 포함: kind=abandoned."], rails, name="Railways")
    with open(os.path.join(OUT, "Roads", "init.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- 안동 확장 도로 색인. 자동 생성(scripts/andong_fetch.py). © OpenStreetMap contributors (ODbL)\n\nlocal Roads = {}\n\nRoads.chunks = {\n")
        for grp, recs in sorted(roads.items()):
            f.write(f'\t{{ module = "{grp}", count = {len(recs)}, wireByDefault = {"false" if grp == "CoreOverlap" else "true"} }},\n')
        f.write('}\n\nfunction Roads.load(name: string): { any }\n\tlocal m = script:FindFirstChild(name)\n\tassert(m and m:IsA("ModuleScript"), "no chunk " .. name)\n\treturn (require :: any)(m)\nend\n\nreturn Roads\n')
    for grp, recs in sorted(land.items()):
        sizes[f"Landuse/{grp}.luau"] = write_module(f"Landuse/{grp}.luau", ["토지이용 면 (OSM landuse/leisure/natural/amenity 부지). polygon = 외곽선 {x,z}, holes = 내부 구멍.", f"구역: {grp} · {len(recs)}면"], recs, name="Landuse")
    with open(os.path.join(OUT, "Landuse", "init.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- 안동 확장 토지이용 색인. 자동 생성. © OpenStreetMap contributors (ODbL)\n\nlocal Landuse = {}\n\nLanduse.chunks = { ")
        f.write(", ".join(f'"{g}"' for g in sorted(land)) + ' }\n\nfunction Landuse.load(name: string): { any }\n\tlocal m = script:FindFirstChild(name)\n\tassert(m and m:IsA("ModuleScript"), "no chunk " .. name)\n\treturn (require :: any)(m)\nend\n\nreturn Landuse\n')
    # Water: 단일 모듈 { areas, lines }
    path = os.path.join(OUT, "Water.luau")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- 수역: 낙동강·반변천 등 (OSM natural=water 멀티폴리곤, waterway 중심선). bbox 로 잘림.\n")
        f.write("-- 자동 생성: scripts/andong_fetch.py build. © OpenStreetMap contributors (ODbL 1.0)\n\nlocal Water = {\n\tareas = {\n")
        for r in water: f.write("\t\t" + lval(r) + ",\n")
        f.write("\t},\n\tlines = {\n")
        for r in wlines: f.write("\t\t" + lval(r) + ",\n")
        f.write("\t},\n}\n\nreturn Water\n")
    sizes["Water.luau"] = os.path.getsize(path)
    path = os.path.join(OUT, "Landmarks.luau")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- 랜드마크·교량·POI·가로수. priority 1 = 핵심(장면 waypoint 후보), 3 = 일반 POI(간판 후보, 미검증).\n")
        f.write("-- x/z = 로컬 미터(+X=동, +Z=남). 자동 생성: scripts/andong_fetch.py build. © OpenStreetMap contributors (ODbL 1.0)\n\nlocal Landmarks = {\n\tplaces = {\n")
        for r in lm: f.write("\t\t" + lval(r) + ",\n")
        f.write("\t},\n\ttrees = {\n")
        for r in trees: f.write("\t\t" + lval(r) + ",\n")
        f.write("\t},\n\ttreeRows = {\n")
        for r in rows: f.write("\t\t" + lval(r) + ",\n")
        f.write("\t},\n}\n\nreturn Landmarks\n")
    sizes["Landmarks.luau"] = os.path.getsize(path)
    stats["files"] = sizes
    stats["buildingChunks"] = [{"module": a, "dong": b, "district": c, "priority": d, "count": e} for a, b, c, d, e in sorted(index)]
    stats["roadChunks"] = {g: len(r) for g, r in roads.items()}
    stats["landuseChunks"] = {g: len(r) for g, r in land.items()}
    stats["waterAreas"] = len(water); stats["waterLines"] = len(wlines); stats["paths"] = len(paths); stats["rails"] = len(rails)
    with open(STATS, "w", encoding="utf-8") as f:
        json.dump(stats, f, ensure_ascii=False, indent=1)
    print(json.dumps(stats, ensure_ascii=False)[:6000])


if __name__ == "__main__":
    main()
