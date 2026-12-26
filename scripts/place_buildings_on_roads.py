"""건물을 도로에 맞춘다: 상가 정면 방향과, 도로 부지로 나온 건물의 이동량을 계산해 Data/BuildingPlacement.luau 로 쓴다.

  python -X utf8 scripts/place_buildings_on_roads.py [--check]

- 정면: 주소의 도로명(예: "강남8길 53" → 강남8길)과 마주 보는 면. 그 도로가 안 보이면 가장 가까운 도로 쪽.
  로드뷰에서 방향을 확인한 건물(RoadviewShops 의 facing·quarterTurn)은 건드리지 않는다.
- 이동: 건물 자료가 최소 외접 사각형이라 모서리가 도로로 나온다. 차도+보도 밖으로 최대 MAX_SHIFT 까지만 민다.
도로(RoadNetwork·Streets)를 다시 만들면 이 스크립트도 다시 돌린다.
"""

import argparse
import math
import os
import re
from collections import Counter

import build_urban_plan_roads as B

DATA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src", "shared", "Data")
OUT = os.path.join(DATA, "BuildingPlacement.luau")
MAX_SHIFT = 3.0
GAP = 0.15
VIEW = 30.0  # 정면에서 차도까지 이보다 멀면 도로를 본다고 치지 않는다
STREET_NAMES = {"SchoolEast": "강남1길", "Gangnam6Gil": "강남6길", "Gangnam6GilEast": "강남6길", "Gangnam7Gil": "강남7길"}


def load_roads():
    out = []
    for line in open(os.path.join(DATA, "RoadNetwork.luau"), encoding="utf-8"):
        m = re.search(r'name = "(.*?)", width = ([\d.]+), walk = ([\d.]+), verified = \w+, points = (.*)', line)
        if m:
            pts = [tuple(map(float, q)) for q in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", m[4])]
            out.append({"name": m[1], "width": float(m[2]), "walk": float(m[3]), "points": pts})
    txt = re.sub(r"--[^\n]*", "", open(os.path.join(DATA, "Streets.luau"), encoding="utf-8").read())
    walks = {}
    for chunk in re.split(r'(?=\bname = ")', txt)[1:]:
        m = re.search(r"\bsidewalk = ([\d.]+)", chunk)
        walks[re.match(r'name = "(.*?)"', chunk)[1]] = float(m[1]) if m else 0.0
    for s in B.parse_streets_luau(os.path.join(DATA, "Streets.luau")):
        out.append({**s, "walk": walks.get(s["name"], 0.0), "name": STREET_NAMES.get(s["name"], s["name"])})
    return out


def load_facts():
    """RoadviewShops 키 → (facing, quarterTurn)."""
    out = {}
    txt = open(os.path.join(DATA, "RoadviewShops.luau"), encoding="utf-8").read()
    for m in re.finditer(r'^\t\["([^"]+)"\] = \{(.*?)^\t\}', txt, re.S | re.M):
        f = re.search(r'^\t\tfacing = "(\w+)"', m[2], re.M)
        out[m[1]] = (f[1] if f else None, bool(re.search(r"^\t\tquarterTurn = 1", m[2], re.M)))
    return out


def ray(p, n, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    den = n[0] * dz - n[1] * dx
    if abs(den) < 1e-9:
        return None
    t = ((a[0] - p[0]) * dz - (a[1] - p[1]) * dx) / den
    u = ((a[0] - p[0]) * n[1] - (a[1] - p[1]) * n[0]) / den
    return t if t >= -3 and 0 <= u <= 1 else None


def front_views(b, blds, roads):
    """면마다 (가장 가까운 차도까지 거리, 주소 도로까지 거리). 다른 건물에 막히면 None."""
    r = math.radians(b["rot"])
    ax, az = (math.cos(r), -math.sin(r)), (math.sin(r), math.cos(r))
    addr = re.match(r"(\S+[길로])\s", b["name"] + " ")
    out = {}
    for side, n, t, h, half in (
        ("S", az, ax, b["depth"] / 2, b["width"] / 2),
        ("N", (-az[0], -az[1]), ax, b["depth"] / 2, b["width"] / 2),
        ("E", ax, az, b["width"] / 2, b["depth"] / 2),
        ("W", (-ax[0], -ax[1]), az, b["width"] / 2, b["depth"] / 2),
    ):
        near = named = None
        for k in (-0.5, 0.0, 0.5):
            p = (b["offsetX"] + n[0] * h + t[0] * half * k, b["offsetZ"] + n[1] * h + t[1] * half * k)
            wall = 99.0
            for e in blds:
                if e is not b and abs(e["offsetX"] - p[0]) < 60 and abs(e["offsetZ"] - p[1]) < 60:
                    for i in range(4):
                        v = ray(p, n, e["corners"][i], e["corners"][(i + 1) % 4])
                        if v is not None and v > 0.3:
                            wall = min(wall, v)
            for rd in roads:
                for q0, q1 in zip(rd["points"], rd["points"][1:]):
                    v = ray(p, n, q0, q1)
                    if v is None or v - rd["width"] / 2 > min(VIEW, wall):
                        continue
                    v -= rd["width"] / 2
                    near = v if near is None else min(near, v)
                    if addr and rd["name"] == addr[1]:
                        named = v if named is None else min(named, v)
        out[side] = (near, named)
    return out


def overlap(c1, c2):
    """두 사각형의 겹친 깊이(m). 떨어져 있으면 0."""
    best = 1e9
    for c in (c1, c2):
        for i in (0, 1):
            ex, ez = c[i + 1][0] - c[i][0], c[i + 1][1] - c[i][1]
            ln = math.hypot(ex, ez) or 1
            nx, nz = -ez / ln, ex / ln
            p1 = [q[0] * nx + q[1] * nz for q in c1]
            p2 = [q[0] * nx + q[1] * nz for q in c2]
            best = min(best, min(max(p1), max(p2)) - max(min(p1), min(p2)))
    return max(0.0, best)


def corners_at(b, dx, dz):
    return [(x + dx, z + dz) for x, z in b["corners"]]


def worst(c, roads, with_walk):
    """가장 깊이 들어온 도로와 밀어낼 방향."""
    best = (0.0, None)
    cx, cz = sum(q[0] for q in c) / 4, sum(q[1] for q in c) / 4
    for rd in roads:
        need = rd["width"] / 2 + (rd["walk"] if with_walk else 0.0) + GAP
        for a, b in zip(rd["points"], rd["points"][1:]):
            if min(a[0], b[0]) - 40 > cx or max(a[0], b[0]) + 40 < cx or min(a[1], b[1]) - 40 > cz or max(a[1], b[1]) + 40 < cz:
                continue
            d = need - B.seg_to_obb_dist(a, b, c)
            if d > best[0] + 1e-6:
                _, t = B.pt_seg_dist(cx, cz, *a, *b)
                vx, vz = cx - a[0] - (b[0] - a[0]) * t, cz - a[1] - (b[1] - a[1]) * t
                ln = math.hypot(vx, vz) or 1
                best = (d, (vx / ln, vz / ln))
    return best


def shift_for(b, near, roads):
    """(dx, dz). 보도까지 비우는 이동을 먼저 찾고, 안 되면 차도만 비운다."""
    base = {id(e): overlap(b["corners"], corners_at(e, *e["shift"])) for e in near}
    for with_walk in (True, False):
        dx = dz = 0.0
        for _ in range(60):
            d, n = worst(corners_at(b, dx, dz), roads, with_walk)
            if d <= 0.02:
                break
            step = min(d, 0.5)
            dx, dz = dx + n[0] * step, dz + n[1] * step
        c = corners_at(b, dx, dz)
        if (
            worst(c, roads, with_walk)[0] <= 0.05
            and math.hypot(dx, dz) <= MAX_SHIFT
            and all(overlap(c, corners_at(e, *e["shift"])) <= base[id(e)] + 0.1 for e in near)
        ):
            return dx, dz
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    roads, facts = load_roads(), load_facts()
    blds = B.parse_vworld_blocks(os.path.join(DATA, "VWorldBlocks.luau"))
    for b in blds:
        b["shift"] = (0.0, 0.0)
    stat, out = Counter(), []
    for b in blds:
        if not (-256 < b["offsetX"] < 532 and -258 < b["offsetZ"] < 346):
            continue
        near = [e for e in blds if e is not b and math.hypot(e["offsetX"] - b["offsetX"], e["offsetZ"] - b["offsetZ"]) < 80]
        rec = {}
        if worst(b["corners"], roads, True)[0] > GAP + 0.05:
            s = shift_for(b, near, roads)
            size = b["width"], b["depth"]
            cut = 0.0
            while not s and cut < 3.0:  # 이웃에 막히면 외접 사각형을 조금 줄여 다시 찾는다
                cut += 0.5
                b["corners"] = B.obb_corners(b["offsetX"], b["offsetZ"], size[0] - cut, size[1] - cut, b["rot"])
                s = shift_for(b, near, roads)
            if s and cut:
                b["width"], b["depth"] = size[0] - cut, size[1] - cut
                rec["cut"] = cut
                stat["shrunk"] += 1
            elif not s:
                b["corners"] = B.obb_corners(b["offsetX"], b["offsetZ"], *size, b["rot"])
            if s:
                b["shift"] = s
                rec["dx"], rec["dz"] = round(s[0], 2), round(s[1], 2)
                stat["moved"] += 1
            else:
                left = worst(b["corners"], roads, False)[0] - GAP
                stat["still in carriageway" if left > 0.05 else "still on sidewalk"] += 1
                print("  cannot clear:", b["name"], b["id"], f"carriageway {max(0, left):.2f} m")
        if b["kind"] == "shophouse":
            fact = facts.get(b["id"]) or facts.get(b["name"])
            if fact and (fact[0] or fact[1]):
                stat["front kept (roadview)"] += 1
            else:
                views = front_views(b, blds, roads)
                named = [(v[1], k) for k, v in views.items() if v[1] is not None]
                anyr = [(v[0], k) for k, v in views.items() if v[0] is not None]
                want = min(named)[1] if named else min(anyr)[1] if anyr else "S"
                if fact and views["S"][0] is not None:
                    want = "S"  # 로드뷰 기록이 있고 정면이 이미 도로를 본다
                if want != "S":
                    rec["facing"] = "north" if want in "NW" else "south"
                    rec["quarterTurn"] = want in "EW"
                    stat["front turned"] += 1
                else:
                    stat["front already right"] += 1
        if rec:
            out.append((b, rec))
    print(dict(stat))
    if args.check:
        return
    lines = [
        "--!strict",
        "-- 건물을 도로에 맞추는 보정. scripts/place_buildings_on_roads.py 자동 생성, 직접 수정 금지.",
        "-- dx·dz: 도로 부지로 나온 건물의 이동량(m). cut: 외접 사각형의 폭·깊이를 줄인 양(m). facing·quarterTurn: 정면이 볼 쪽(주소의 도로명으로 추정).",
        "",
        "export type Placement = { dx: number?, dz: number?, cut: number?, facing: string?, quarterTurn: boolean? }",
        "",
        "local BuildingPlacement: { [string]: Placement } = {",
    ]
    for b, rec in out:
        f = []
        if "dx" in rec:
            f.append(f"dx = {rec['dx']}, dz = {rec['dz']}")
        if "cut" in rec:
            f.append(f"cut = {rec['cut']}")
        if "facing" in rec:
            f.append(f'facing = "{rec["facing"]}"' + (", quarterTurn = true" if rec["quarterTurn"] else ""))
        lines.append(f'\t["{b["id"]}"] = {{ {", ".join(f)} }}, -- {b["name"]}')
    lines += ["}", "", "return BuildingPlacement", ""]
    open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(lines))


if __name__ == "__main__":
    main()
