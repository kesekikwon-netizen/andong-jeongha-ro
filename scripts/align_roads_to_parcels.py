"""도로 중심선·폭을 도시계획도로 경계(LT_C_UPISUQ151)에 맞춘다 → Data/RoadNetwork.luau 재작성.

왜: 기존 중심선은 로드뷰 촬영차 주행선(한쪽 차로)이라, 넓은 길일수록 실제 도로 한가운데에서
벗어나 있었다(강남9길 7m, 충효로 10m). 경계 폴리곤의 가운데 선을 구해 위치와 폭을 다시 정한다.

  1) 도로 폴리곤 합집합을 0.5m 격자로 칠하고 세선화 → 교차점 그래프
  2) 교차점 부근의 휨을 버리고, 이웃 구간 직선들의 교점으로 교차점을 다시 잡는다
  3) 도로부지 폭 → 차도 폭 + 보도 폭(cross_section)
  4) 학교 둘레 8개 도로(Data/Streets)와 겹치는 부분은 뺀다
  5) 경계 폴리곤이 없는 단지 안길은 기존 선형을 남기고 끝만 새 도로에 붙인다

  py -3 scripts/align_roads_to_parcels.py [--check]    # --check 는 파일을 쓰지 않는다
"""
from __future__ import annotations

import argparse
import json
import math
import os
from collections import defaultdict

from PIL import Image, ImageDraw

import build_urban_plan_roads as B

ROOT = B.ROOT
DATA = os.path.join(ROOT, "src", "shared", "Data")
OUT = os.path.join(DATA, "RoadNetwork.luau")
BASE = os.path.join(ROOT, "data", "observations", "roadnetwork_before_alignment.luau")  # 이름·단지 안길 출처(고정)
CADASTRAL = os.path.join(ROOT, "data", "observations", "vworld_cadastral_core.json")
NODES = os.path.join(ROOT, "data", "observations", "roadview_2026-12-25_gangnamdong_nodes.json")

RES = 0.5
X0, Z0, X1, Z1 = -290.0, -290.0, 566.0, 380.0  # 격자(경계보다 넓게)
KEEP = (-268.0, -270.0, 544.0, 358.0)  # 남길 범위(DistrictBounds + 12m: 방벽 관문 계산용)
W, H = int((X1 - X0) / RES), int((Z1 - Z0) / RES)


def cross_section(row: float) -> tuple[float, float]:
    """도로부지 폭 → (차도 폭, 한쪽 보도 폭). 국내 도시계획도로 표준 횡단 구성을 따른 추정치."""
    if row < 9.4:  # 소로 8m 이하: 보도 없는 이면도로(양쪽 측구 0.45m)
        return max(4.0, round((row - 0.9) * 2) / 2), 0.0
    if row < 12.5:
        return 7.5, round((row - 7.5) / 2 - 0.05, 1)
    if row < 17.5:  # 중로2류 15m: 2차로
        return 9.5, round((row - 9.5) / 2 - 0.05, 1)
    if row < 21.5:  # 중로1류 20m: 4차로
        return 14.0, round((row - 14.0) / 2 - 0.05, 1)
    if row < 26:
        return 15.0, 3.5
    return 20.0, round(min(5.0, (row - 20.0) / 2 - 0.05), 1)  # 대로2류 30m: 6차로


def cell(p):
    return (p[0] - X0) / RES, (p[1] - Z0) / RES


def world(c):
    return X0 + (c[0] + 0.5) * RES, Z0 + (c[1] + 0.5) * RES


def road_mask(cad) -> tuple[bytearray, bytearray]:
    """(모든 계획도로, 보행자도로 등 소로3류) 마스크."""
    im, walk = Image.new("L", (W, H)), Image.new("L", (W, H))
    for f in cad["layers"]["LT_C_UPISUQ151"]:
        dgm = f["properties"].get("dgm_nm") or ""
        if dgm == "대로1류":  # 코어 밖 외곽 간선
            continue
        for rings in f["geometry"]["coordinates"]:  # 바깥 고리 + 구멍(가운데 블록)
            one = Image.new("1", (W, H))
            o = ImageDraw.Draw(one)
            outer = [cell(B.to_m(*q[:2])) for q in rings[0]]
            o.polygon(outer, fill=1)
            o.line(outer + [outer[0]], fill=1, width=2)  # 맞닿은 폴리곤 사이 실금 메움
            for hole in rings[1:]:
                o.polygon([cell(B.to_m(*q[:2])) for q in hole], fill=0)
            im.paste(1, mask=one)
            if dgm == "소로3류":
                walk.paste(1, mask=one)
    for x in range(W):  # 테두리는 비워 이웃 검사를 단순하게
        im.putpixel((x, 0), 0), im.putpixel((x, H - 1), 0)
    for y in range(H):
        im.putpixel((0, y), 0), im.putpixel((W - 1, y), 0)
    return bytearray(im.tobytes()), bytearray(walk.tobytes())


NB = (-W, -W + 1, 1, W + 1, W, W - 1, -1, -W - 1)  # P2..P9 시계방향


def distance(m: bytearray) -> list[float]:
    """칸 중심 → 바깥 가장 가까운 칸까지 거리(m), 3-4 챔퍼."""
    big = 10**6
    d = [big if v else 0 for v in m]
    for i in range(W + 1, W * H - W - 1):
        if d[i]:
            d[i] = min(d[i], d[i - 1] + 3, d[i - W] + 3, d[i - W - 1] + 4, d[i - W + 1] + 4)
    for i in range(W * H - W - 2, W, -1):
        if d[i]:
            d[i] = min(d[i], d[i + 1] + 3, d[i + W] + 3, d[i + W + 1] + 4, d[i + W - 1] + 4)
    return [v / 3 * RES for v in d]


def thin(m: bytearray) -> set[int]:
    """Zhang-Suen 세선화."""
    m = bytearray(m)
    act = {i for i in range(W, W * H - W) if m[i]}
    while True:
        changed = False
        for phase in (0, 1):
            kill = []
            for i in act:
                n = [m[i + o] for o in NB]
                s = sum(n)
                if s < 2 or s > 6:
                    continue
                if sum(1 for k in range(8) if not n[k] and n[(k + 1) % 8]) != 1:
                    continue
                if phase == 0:
                    if n[0] and n[2] and n[4] or n[2] and n[4] and n[6]:
                        continue
                elif n[0] and n[2] and n[6] or n[0] and n[4] and n[6]:
                    continue
                kill.append(i)
            for i in kill:
                m[i] = 0
                act.discard(i)
            changed = changed or bool(kill)
        if not changed:
            return act


def trace(sk: set[int]):
    """세선 → (교차점 목록, 구간 [(a, b, 칸 목록)])."""
    deg = {i: [i + o for o in NB if i + o in sk] for i in sk}
    node_px = {i for i, n in deg.items() if len(n) != 2}
    # 붙어 있는 교차 칸을 하나로 묶는다
    cid, nodes = {}, []
    for i in node_px:
        if i in cid:
            continue
        group, st = [], [i]
        cid[i] = len(nodes)
        while st:
            c = st.pop()
            group.append(c)
            for n in deg[c]:
                if n in node_px and n not in cid:
                    cid[n] = cid[c]
                    st.append(n)
        nodes.append(world((sum(g % W for g in group) / len(group), sum(g // W for g in group) / len(group))))
    edges, seen = [], set()
    for i in node_px:
        for n in deg[i]:
            if n in node_px or (i, n) in seen:
                continue
            path, prev, cur = [i, n], i, n
            while cur not in node_px:
                nx = [q for q in deg[cur] if q != prev and q not in path[-3:]]
                near = [q for q in nx if q in node_px]
                if not nx:
                    break
                prev, cur = cur, (near or nx)[0]
                path.append(cur)
            if cur in node_px:
                seen.add((path[-1], path[-2]))
                seen.add((i, n))
                edges.append([cid[i], cid[cur], path])
    return nodes, edges


def seg_len(pts):
    return B.poly_len(pts)


def build_graph(dist, sk):
    nodes, raw = trace(sk)
    edges = [{"a": a, "b": b, "px": px, "pts": [world((i % W, i // W)) for i in px]} for a, b, px in raw]
    # 잔가지(모서리로 뻗는 세선) 제거: 끝이 막혀 있고 길이가 도로 반폭의 1.6배보다 짧다
    while True:
        deg = defaultdict(list)
        for e in edges:
            deg[e["a"]].append(e)
            deg[e["b"]].append(e)
        bad = None
        for e in edges:
            for t, o in ((e["a"], e["b"]), (e["b"], e["a"])):
                if len(deg[t]) == 1 and len(deg[o]) > 1 and seg_len(e["pts"]) < max(12, 2.6 * dist[e["px"][0 if o == e["a"] else -1]]):
                    bad = e
        if bad:
            edges.remove(bad)
            continue
        # 차수 2가 된 교차점은 이어 붙인다
        join = next((n for n, es in deg.items() if len(es) == 2 and es[0] is not es[1]), None)
        if join is None:
            break
        e, f = deg[join]
        if e["a"] == join:
            e = {"a": e["b"], "b": e["a"], "px": e["px"][::-1], "pts": e["pts"][::-1]}
        if f["b"] == join:
            f = {"a": f["b"], "b": f["a"], "px": f["px"][::-1], "pts": f["pts"][::-1]}
        edges = [g for g in edges if g is not deg[join][0] and g is not deg[join][1]]
        edges.append({"a": e["a"], "b": f["b"], "px": e["px"] + f["px"][1:], "pts": e["pts"] + f["pts"][1:]})
    return nodes, edges


def merge_close(nodes, edges, dist):
    """엇갈린 세선 때문에 둘로 갈라진 한 교차로를 합친다(짧은 연결 구간 < 도로 반폭)."""
    while True:
        hit = None
        for e in edges:
            half = max(dist[e["px"][0]], dist[e["px"][-1]])
            if e["a"] != e["b"] and seg_len(e["pts"]) < max(5.0, half * 0.9):
                hit = e
                break
        if not hit:
            return
        a, b = hit["a"], hit["b"]
        nodes[a] = ((nodes[a][0] + nodes[b][0]) / 2, (nodes[a][1] + nodes[b][1]) / 2)
        edges.remove(hit)
        for e in edges:
            for k in ("a", "b"):
                if e[k] == b:
                    e[k] = a
        edges[:] = [e for e in edges if not (e["a"] == e["b"] and seg_len(e["pts"]) < 25)]


def ray_width(mask, p, d, limit=22.0):
    """p 에서 d 에 수직으로 도로 경계까지 (왼쪽, 오른쪽) 거리. 경계가 멀면(교차로) None."""
    nx, nz = -d[1], d[0]

    def go(sgn):
        t = 0.0
        while t < limit:
            x, y = cell((p[0] + nx * sgn * t, p[1] + nz * sgn * t))
            if not (0 <= x < W and 0 <= y < H) or not mask[int(y) * W + int(x)]:
                return t
            t += 0.25
        return None

    a, b = go(-1), go(1)
    return None if a is None or b is None else (a, b)


def chains(nodes, edges):
    """교차점에서 폭이 비슷하고 곧게 이어지는 구간끼리 묶어 '한 길'로 만든다."""
    for e in edges:
        body = sorted(DIST[i] for i in e["px"][len(e["px"]) // 4 : max(1, len(e["px"]) * 3 // 4)] or e["px"])
        e["half"] = body[len(body) // 2]
    ends = defaultdict(list)

    def heading(e, k):
        pts = e["pts"] if k == "a" else e["pts"][::-1]
        L = seg_len(pts)
        lo, hi = min(e["half"] * 1.5, L * 0.3), min(e["half"] * 1.5 + 25, L * 0.9)
        s, q = 0.0, []
        for u, v in zip(pts, pts[1:]):
            s += math.hypot(v[0] - u[0], v[1] - u[1])
            if lo <= s <= hi:
                q.append(v)
        if len(q) < 2:
            q = [pts[0], pts[-1]]
        ln = math.hypot(q[-1][0] - q[0][0], q[-1][1] - q[0][1]) or 1
        return (q[-1][0] - q[0][0]) / ln, (q[-1][1] - q[0][1]) / ln

    for e in edges:
        for k in ("a", "b"):
            ends[e[k]].append((e, k, heading(e, k)))
    link = {}
    for n, es in ends.items():
        cand = []
        for i in range(len(es)):
            for j in range(i + 1, len(es)):
                (e, _, h), (f, _, g) = es[i], es[j]
                dot = -(h[0] * g[0] + h[1] * g[1])
                ratio = min(e["half"], f["half"]) / max(e["half"], f["half"])
                if e is not f and dot > 0.87 and ratio > 0.86:
                    cand.append((dot + 0.3 * ratio + 0.01 * min(e["half"], f["half"]), i, j))
        used = set()
        for _, i, j in sorted(cand, reverse=True):
            if i not in used and j not in used:
                used |= {i, j}
                link[id(es[i][0]), es[i][1]] = es[j][:2]
                link[id(es[j][0]), es[j][1]] = es[i][:2]
    out, done = [], set()
    for start in edges:
        if id(start) in done:
            continue
        # 한쪽 끝까지 되짚어 간 뒤 앞으로 모은다
        e, k = start, "a"
        seen = {id(e)}
        while (id(e), k) in link:
            f, fk = link[id(e), k]
            if id(f) in seen:
                break
            seen.add(id(f))
            e, k = f, "b" if fk == "a" else "a"
        seq, cur, k_in = [], e, k
        while True:
            done.add(id(cur))
            fwd = k_in == "a"
            seq.append((cur, fwd))
            k_out = "b" if fwd else "a"
            nx = link.get((id(cur), k_out))
            if not nx or id(nx[0]) in done:
                break
            cur, k_in = nx
        ids, pts = [], []
        for c, fwd in seq:
            q = c["pts"] if fwd else c["pts"][::-1]
            ids.append(c["a"] if fwd else c["b"])
            pts += q if not pts else q[1:]
        ids.append(seq[-1][0]["b"] if seq[-1][1] else seq[-1][0]["a"])
        total = sum(seg_len(c["pts"]) for c, _ in seq)
        half = sum(c["half"] * seg_len(c["pts"]) for c, _ in seq) / max(total, 1e-6)
        out.append({"ids": ids, "pts": pts, "half": half})
    return out


def corners(sm, idx):
    """폭을 잴 수 없어 비어 있는 꺾인 모퉁이는 앞뒤 직선의 교점으로 채운다(모퉁이를 가로질러 자르지 않게)."""
    out = [sm[0]]
    for i in range(1, len(sm)):
        if idx[i] - idx[i - 1] > 4:
            p, q = sm[i - 1], sm[i]
            u, v = sm[max(0, i - 9)], sm[min(len(sm) - 1, i + 8)]
            d, e = (p[0] - u[0], p[1] - u[1]), (q[0] - v[0], q[1] - v[1])
            ld, le = math.hypot(*d), math.hypot(*e)
            if ld > 2 and le > 2:
                d, e = (d[0] / ld, d[1] / ld), (e[0] / le, e[1] / le)
                den = d[0] * e[1] - d[1] * e[0]
                if abs(den) > 0.25:
                    r = (q[0] - p[0], q[1] - p[1])
                    t = (r[0] * e[1] - r[1] * e[0]) / den
                    w = (r[0] * d[1] - r[1] * d[0]) / den
                    lim = 1.3 * math.hypot(*r)
                    if 0 < t < lim and 0 < w < lim:
                        out.append((p[0] + d[0] * t, p[1] + d[1] * t))
        out.append(sm[i])
    return out


def fit(chs, mask):
    """한 길의 중심선: 교차로 바깥에서 잰 좌우 경계의 가운데 점들을 잇고, 샛길 끝은 큰길 중심선에 붙인다."""
    cnt = defaultdict(int)
    for c in chs:
        for k, n in enumerate(c["ids"]):
            cnt[n] += 1 if k in (0, len(c["ids"]) - 1) else 2
    for c in chs:
        s = resample(c["pts"], 1.0)
        # 방향을 넓게 잡아 세선의 잔떨림을 없앤다
        good, wid = [], []
        skip = []
        for k in (0, -1):  # 끝 교차로 안쪽(상대 길 반폭)은 세선이 휘므로 재지 않는다
            hs = [o["half"] for o in chs if o is not c and c["ids"][k] in o["ids"]]
            skip.append(min(1.3 * max(hs, default=0) + (2 if hs else 0), len(s) * 0.3))
        for i in range(0, len(s)):
            if i < skip[0] or i > len(s) - 1 - skip[1]:
                continue
            u, v = s[max(0, i - 9)], s[min(len(s) - 1, i + 9)]
            ln = math.hypot(v[0] - u[0], v[1] - u[1])
            if ln < 4:
                continue
            d = ((v[0] - u[0]) / ln, (v[1] - u[1]) / ln)
            r = ray_width(mask, s[i], d)
            if r and abs(r[0] + r[1] - 2 * c["half"]) < max(2.0, 0.3 * c["half"]):
                m = (r[1] - r[0]) / 2
                good.append((i, (s[i][0] - d[1] * m, s[i][1] + d[0] * m)))
                wid.append(r[0] + r[1])
        if len(good) > 12:  # 모서리 가각(모퉁이 깎임) 때문에 넓게 재인 곳을 뺀다
            mid = sorted(wid)[len(wid) // 2]
            ok = [i for i, w in enumerate(wid) if abs(w - mid) < 1.3]
            if len(ok) > 8 and good[ok[0]][0] - good[0][0] < 15 and good[-1][0] - good[ok[-1]][0] < 15:
                good, wid = [good[i] for i in ok], [wid[i] for i in ok]
        if len(good) < 4:
            good = [(0, s[0]), (len(s) - 1, s[-1])]
            wid = [2 * c["half"]]
        # 이면도로는 좁은 쪽 폭을 따른다(넓은 구간 기준이면 건물을 파고든다)
        c["row"] = sorted(wid)[len(wid) // (4 if c["half"] < 6 else 2)] - 0.4  # 실금 메움 선 두께만큼 넓게 칠해진 몫
        # 이동 평균으로 매끈하게
        sm = []
        for i, (k, p) in enumerate(good):
            q = [g for j, g in good[max(0, i - 4) : i + 5] if abs(j - k) <= 4]
            r = min(len([1 for j, _ in good[max(0, i - 4) : i] if k - j <= 4]), len([1 for j, _ in good[i + 1 : i + 5] if j - k <= 4]))
            q = [g for _, g in good[i - r : i + r + 1]]
            sm.append((sum(a[0] for a in q) / len(q), sum(a[1] for a in q) / len(q)))
        c["line"] = B.dp_open(corners(sm, [k for k, _ in good]), max(0.45, 0.13 * c["half"]))
        c["ends"] = (s[0], s[-1])
    # 끝점 처리: 넓은 길부터 확정하고, 좁은 길 끝은 이미 확정된 길과의 교점으로
    chs.sort(key=lambda c: -c["row"])
    for idx, c in enumerate(chs):
        for k in (0, -1):
            n = c["ids"][k]
            line = c["line"]
            p, q = (line[0], line[1]) if k == 0 else (line[-1], line[-2])
            ln = math.hypot(p[0] - q[0], p[1] - q[1]) or 1
            d = ((p[0] - q[0]) / ln, (p[1] - q[1]) / ln)
            others = [o for o in chs if o is not c and n in o["ids"]]
            if cnt[n] < 2 or not others:
                end = c["ends"][k]
                t = max(0.0, (end[0] - p[0]) * d[0] + (end[1] - p[1]) * d[1]) + c["half"]
                while t > 0:  # 도로 경계 안쪽까지만 늘인다
                    x, y = cell((p[0] + d[0] * t, p[1] + d[1] * t))
                    if 0 <= x < W and 0 <= y < H and mask[int(y) * W + int(x)]:
                        break
                    t -= 0.5
                e = (p[0] + d[0] * t, p[1] + d[1] * t)
            else:
                best = None
                for o in others:
                    ol = o["line"]
                    for i in range(len(ol) - 1):
                        a, b = ol[i], ol[i + 1]
                        ex, ez = b[0] - a[0], b[1] - a[1]
                        den = d[0] * ez - d[1] * ex
                        if abs(den) < 0.25 * math.hypot(ex, ez):
                            continue
                        rx, rz = a[0] - p[0], a[1] - p[1]
                        t = (rx * ez - rz * ex) / den
                        u = (rx * d[1] - rz * d[0]) / den
                        lo = -1.5 if i == 0 else 0.0  # 상대 길의 끝이면 조금 연장해서 만난다
                        hi = 2.5 if i == len(ol) - 2 else 1.0
                        if lo * 1.0 <= u <= hi and -c["row"] - 10 < t < o["row"] + 25 and (best is None or abs(t) < best[0]):
                            best = (abs(t), (p[0] + d[0] * t, p[1] + d[1] * t))
                e = best[1] if best else min(
                    (B_project(p, o["line"]) for o in others), key=lambda z: math.hypot(z[0] - p[0], z[1] - p[1])
                )
            if k == 0:
                c["line"] = [e] + (line[1:] if math.hypot(e[0] - p[0], e[1] - p[1]) < 6 or cnt[n] < 2 else line)
            else:
                c["line"] = (line[:-1] if math.hypot(e[0] - p[0], e[1] - p[1]) < 6 or cnt[n] < 2 else line) + [e]
        c["line"] = B.dp_open(c["line"], max(0.3, 0.13 * c["half"]))


def B_project(p, line):
    best = None
    for a, b in zip(line, line[1:]):
        q, t = B.pt_seg_dist(*p, *a, *b)
        if best is None or q < best[0]:
            best = (q, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return best[1]


def split_major(chs):
    """둘 다 2차로 이상인 네거리에서는 구간을 나눈다(횡단보도·정지선이 네 방향에 생기도록)."""
    out = []
    for c in chs:
        cuts = []
        if cross_section(c["row"])[0] >= 7.5:
            for o in chs:
                if o is c or cross_section(o["row"])[0] < 7.5 or not set(o["ids"][1:-1]) & set(c["ids"][1:-1]):
                    continue
                for a, b in zip(c["line"], c["line"][1:]):
                    for g, h in zip(o["line"], o["line"][1:]):
                        den = (b[0] - a[0]) * (h[1] - g[1]) - (b[1] - a[1]) * (h[0] - g[0])
                        if abs(den) < 1e-6:
                            continue
                        t = ((g[0] - a[0]) * (h[1] - g[1]) - (g[1] - a[1]) * (h[0] - g[0])) / den
                        u = ((g[0] - a[0]) * (b[1] - a[1]) - (g[1] - a[1]) * (b[0] - a[0])) / den
                        if 0 <= t <= 1 and 0 <= u <= 1:
                            cuts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        parts, cur = [], [c["line"][0]]
        for a, b in zip(c["line"], c["line"][1:]):
            on = sorted(
                (math.hypot(q[0] - a[0], q[1] - a[1]), q) for q in cuts if B.pt_seg_dist(*q, *a, *b)[0] < 1e-3
            )
            for _, q in on:
                if math.hypot(q[0] - cur[-1][0], q[1] - cur[-1][1]) > 0.5:
                    parts.append(cur + [q])
                    cur = [q]
            if math.hypot(b[0] - cur[-1][0], b[1] - cur[-1][1]) > 0.05:
                cur.append(b)
        if len(cur) > 1:
            parts.append(cur)
        out += [{**c, "line": q} for q in parts]
    return out


def near_dir(p, d, roads, reach, cosmin=0.9):
    """p 근처(reach)에서 방향 d 와 나란한 도로가 있으면 (거리, 도로)."""
    best = None
    for r in roads:
        for a, b in zip(r["points"], r["points"][1:]):
            ln = math.hypot(b[0] - a[0], b[1] - a[1])
            if ln < 0.1 or abs(((b[0] - a[0]) * d[0] + (b[1] - a[1]) * d[1]) / ln) < cosmin:
                continue
            q, _ = B.pt_seg_dist(p[0], p[1], a[0], a[1], b[0], b[1])
            if q <= reach and (best is None or q < best[0]):
                best = (q, r)
    return best


def resample(pts, step=1.0):
    out = []
    for a, b in zip(pts, pts[1:]):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, math.ceil(L / step))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out + [pts[-1]]


def direction(pts, k):
    a, b = (pts[0], pts[1]) if k == 0 else (pts[-1], pts[-2])
    ln = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
    return (b[0] - a[0]) / ln, (b[1] - a[1]) / ln


def parallel_share(s, roads, reach):
    hit = 0
    for p, q in zip(s, s[1:]):
        ln = math.hypot(q[0] - p[0], q[1] - p[1]) or 1
        hit += near_dir(p, ((q[0] - p[0]) / ln, (q[1] - p[1]) / ln), roads, reach) is not None
    return hit / max(1, len(s) - 1)


def runs_where(pts, keep):
    """keep(p, 방향) 인 연속 구간들."""
    s = resample(pts)
    out, cur = [], []
    for i, p in enumerate(s):
        q, r = s[max(0, i - 1)], s[min(len(s) - 1, i + 1)]
        ln = math.hypot(r[0] - q[0], r[1] - q[1]) or 1
        if keep(p, ((r[0] - q[0]) / ln, (r[1] - q[1]) / ln)):
            cur.append(p)
        else:
            if len(cur) > 1:
                out.append(cur)
            cur = []
    if len(cur) > 1:
        out.append(cur)
    return [B.dp_open(c, 0.15) for c in out]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    cad = json.load(open(CADASTRAL, encoding="utf-8"))
    old = B.parse_road_luau(BASE)
    streets = B.parse_streets_luau(os.path.join(DATA, "Streets.luau"))
    buildings = B.parse_vworld_blocks(os.path.join(DATA, "VWorldBlocks.luau"))
    shots = json.load(open(NODES, encoding="utf-8"))
    car = [B.to_m(n["wgsx"], n["wgsy"]) for n in shots]
    named = [(p, n["st_name"]) for p, n in zip(car, shots) if n["st_name"] and X0 < p[0] < X1 and Z0 < p[1] < Z1]
    car = [p for p in car if X0 < p[0] < X1 and Z0 < p[1] < Z1]

    mask, walk = road_mask(cad)
    global DIST
    DIST = dist = distance(mask)
    nodes, edges = build_graph(dist, thin(mask))
    merge_close(nodes, edges, dist)
    chs = chains(nodes, edges)
    fit(chs, mask)
    chs = split_major(chs)

    roads = []
    for e in chs:
        row = e["row"]
        width, side = cross_section(row)
        line = e["line"]
        on = [walk[int(y) * W + int(x)] for x, y in (cell(p) for p in resample(line)) if 0 <= x < W and 0 <= y < H]
        foot = sum(on) > 0.6 * len(on)
        votes = defaultdict(float)
        for q, nm in named:  # 로드뷰 촬영점에 기록된 도로명
            if min(B.pt_seg_dist(q[0], q[1], *a, *b)[0] for a, b in zip(line, line[1:])) < row / 2:
                votes[nm] += 1
        name = max(votes, key=votes.get) if votes else ("보행자도로" if foot else "")
        if foot:
            width, side = max(3.0, min(5.0, row - 0.9)), 0.0
        for clip in B.clip_polyline_to_rect(line, KEEP):
            # 학교 둘레 도로(Streets)가 이미 그리는 부분은 뺀다
            for run in runs_where(clip, lambda p, d: near_dir(p, d, streets, 5.0) is None):
                if seg_len(run) >= 6:
                    for k in (0, -1):  # 같은 길이 Streets 구간 끝에서 이어지면 그 끝에 맞춘다
                        for st in streets:
                            for q in (st["points"][0], st["points"][-1]):
                                if math.hypot(q[0] - run[k][0], q[1] - run[k][1]) < 11 and near_dir(run[k], direction(run, k), [st], 12.0):
                                    while len(run) > 2 and math.hypot(run[1 if k == 0 else -2][0] - q[0], run[1 if k == 0 else -2][1] - q[1]) < 20:
                                        run.pop(1 if k == 0 else -2)
                                    run[k] = q
                    roads.append({"name": name, "width": width, "walk": side, "points": run, "source": "parcel", "row": row})

    # 단지 안길: 계획도로 바깥에 있는 기존 선형만 남기고 끝을 새 도로 중심선에 붙인다
    def off_mask(p, _d):
        x, y = cell(p)
        x, y = int(x), int(y)
        return 0 <= x < W and 0 <= y < H and not mask[y * W + x]

    main_roads = roads + streets
    kept, inner = 0, []
    for r in old:
        for clip in B.clip_polyline_to_rect(r["points"], KEEP):
            for run in runs_where(clip, off_mask):
                if seg_len(run) < 14:
                    continue
                # 큰길 옆에 나란히 붙은 조각은 같은 길의 옛 선형이므로 버린다
                s = resample(run, 3.0)
                hug = 0
                for i, p in enumerate(s[:-1]):
                    ln = math.hypot(s[i + 1][0] - p[0], s[i + 1][1] - p[1]) or 1
                    d = ((s[i + 1][0] - p[0]) / ln, (s[i + 1][1] - p[1]) / ln)
                    n = near_dir(p, d, main_roads, 16.0)
                    if n and n[0] < n[1]["width"] / 2 + n[1].get("walk", 2.5) + 4:
                        hug += 1
                if hug > 0.5 * (len(s) - 1):
                    continue
                pts = run[:]
                for k in (0, -1):
                    best = None
                    for m in main_roads:
                        for a, b in zip(m["points"], m["points"][1:]):
                            q, t = B.pt_seg_dist(*pts[k], *a, *b)
                            if best is None or q < best[0]:
                                best = (q, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), m)
                    if best and best[0] < best[2]["width"] / 2 + best[2].get("walk", 3.0) + 3:
                        pts = [best[1]] + pts if k == 0 else pts + [best[1]]
                if parallel_share(s, inner, 5.0) > 0.6:
                    continue  # 같은 안길이 두 자료에 중복
                clear = B.min_building_clearance(run, buildings, skip_inside=0.0)
                w = max(4.0, min(6.0, r["width"], math.floor((clear - 0.4) * 4) / 2))
                # 이름 붙은 길 이름을 단지 안길이 물려받지 않게 한다
                nm = r["name"] if ("차" in r["name"] or "석미" in r["name"] or "internal" in r["name"]) else ""
                roads.append({"name": nm, "width": w, "walk": 0.0, "points": pts, "source": "inner", "row": w})
                inner.append(roads[-1])
                kept += 1

    report(roads, streets, mask, car, buildings)
    print("parcel roads", len(roads) - kept, "inner", kept)
    if args.check:
        return roads
    lines = [
        "--!strict",
        "-- 전 구역 도로망. scripts/align_roads_to_parcels.py 자동 생성, 직접 수정 금지.",
        "-- verified=true: 중심선이 도시계획도로 경계(VWorld LT_C_UPISUQ151)의 가운데. 폭은 부지 폭에서 나눈 추정치.",
        "-- verified=false: 경계 자료가 없는 아파트 단지 안길(OSM·로드뷰 선형).",
        "-- points: { x, z } (m, +X=동, +Z=남). width: 차도 폭. walk: 한쪽 보도 폭(0이면 보도 없는 이면도로).",
        "-- 학교 둘레 8개 도로는 Data/Streets 가 그리므로 여기서 빠진다.",
        "",
        "export type Road = { name: string, width: number, walk: number, verified: boolean, points: { { number } } }",
        "",
        "local RoadNetwork: { Road } = {",
    ]
    for r in roads:
        pts = ", ".join(f"{{ {p[0]:.2f}, {p[1]:.2f} }}" for p in r["points"])
        v = "true" if r["source"] == "parcel" else "false"
        lines.append(f'\t{{ name = "{r["name"]}", width = {r["width"]:.1f}, walk = {r["walk"]:.1f}, verified = {v}, points = {{ {pts} }} }},')
    lines += ["}", "", "return RoadNetwork", ""]
    open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    return roads


def report(roads, streets, mask, car, buildings):
    allr = roads + streets
    im = Image.new("L", (W, H))
    d = ImageDraw.Draw(im)
    for r in allr:
        hw = r["width"] / 2 + r.get("walk", 2.0)
        for a, b in zip(r["points"], r["points"][1:]):
            L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
            n = (-(b[1] - a[1]) / L * hw, (b[0] - a[0]) / L * hw)
            d.polygon([cell(q) for q in ((a[0] + n[0], a[1] + n[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1]), (a[0] - n[0], a[1] - n[1]))], fill=1)
        for p in r["points"]:
            c, k = cell(p), hw / RES
            d.ellipse([c[0] - k, c[1] - k, c[0] + k, c[1] + k], fill=1)
    got = im.tobytes()
    i0, i1 = int((-256 - X0) / RES), int((532 - X0) / RES)
    tot = hit = 0
    for y in range(int((-258 - Z0) / RES), int((346 - Z0) / RES)):
        for x in range(i0, i1):
            i = y * W + x
            if mask[i]:
                tot += 1
                hit += got[i]
    off = sum(1 for p in car if B.min_dist_to_roads(p[0], p[1], allr) > 12)
    inside = 0
    for r in roads:
        for b in buildings:
            for a, c in zip(r["points"], r["points"][1:]):
                q = B.seg_to_obb_dist(a, c, b["corners"])
                if q < r["width"] / 2 - 0.05:
                    inside += 1
                    print(f"  building {r['width'] / 2 - q:.2f} m into road:", b["name"], b["id"], r["name"], r["source"], r["width"], round(r["row"], 1))
                    break
    print(f"planned road covered {hit / tot:.1%} ({(tot - hit) * RES * RES:.0f} m2 left), camera-car points >12 m from a road: {off}/{len(car)}, buildings in carriageway: {inside}")


if __name__ == "__main__":
    main()
