"""Roller coaster route through Jeongha-dong: control points -> src/shared/Data/CoasterPath.luau

Metres, map axes (+x east, +z south, y up). Points are what the middle of the track passes through.
Run: uv run --no-project --python 3.12 --with numpy --with scipy python scripts/coaster_path.py [heights.npy picture.png]
"""

import math
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d

G = 9.81
STEP = 1.0  # m between samples while computing
OUT = Path(__file__).resolve().parent.parent / "src/shared/Data/CoasterPath.luau"

P: list[tuple[float, float, float]] = []  # x, y, z
UPS: dict[int, tuple[float, float, float]] = {}  # point index -> up inside a loop
MARK: dict[str, int] = {}  # name -> point index


def go(*pts):
    for x, z, y in pts:
        P.append((x, y, z))


def mark(name):
    MARK[name] = len(P)


def loop(x, z, y, heading, high, side, n=22):
    """Vertical loop entered at x, z, y; heading in degrees (0 east, 90 south); moves `side` m to the right.

    The bend grows slowly from nothing, is sharpest at the top where the train is slow, and fades out again.
    """
    dx, dz = math.cos(math.radians(heading)), math.sin(math.radians(heading))
    q = np.linspace(0, 1, 2001)
    edge = np.clip(np.minimum(q, 1 - q) / 0.22, 0, 1)
    bend = edge * edge * (3 - 2 * edge) * (0.52 + 0.48 * np.sin(math.pi * q) ** 3)
    t = np.concatenate([[0], np.cumsum((bend[1:] + bend[:-1]) / 2)])
    t *= 2 * math.pi / t[-1]
    a = np.concatenate([[0], np.cumsum((np.cos(t)[1:] + np.cos(t)[:-1]) / 2)])
    h = np.concatenate([[0], np.cumsum((np.sin(t)[1:] + np.sin(t)[:-1]) / 2)])
    a, h = a * high / h.max(), h * high / h.max()
    for i in range(0, 2001, 2000 // n if 2000 % n == 0 else 80):
        s = side * (q[i] - math.sin(2 * math.pi * q[i]) / (2 * math.pi))
        UPS[len(P)] = (-math.sin(t[i]) * dx, math.cos(t[i]), -math.sin(t[i]) * dz)
        P.append((x + a[i] * dx - s * dz, y + h[i], z + a[i] * dz + s * dx))
    print("loop ends at", [round(c, 1) for c in P[-1]])


def route():
    # station on the west edge of the playground, heading south
    mark("station")
    go((80.6, 138, 7), (81.6, 146, 7), (82.6, 154, 7), (83.6, 162, 7))
    mark("lift")
    go((84.7, 170.5, 8.2), (86.6, 186, 20), (88.6, 203, 36), (90.6, 220, 52), (92.6, 237, 68))
    mark("crest")
    go((95.5, 251, 77), (103, 262, 79), (115, 264.5, 77))
    mark("drop")
    go((128, 259.6, 63), (138, 256.6, 46), (149, 253.6, 29.5), (162, 250.4, 16.5), (178, 247, 8.5), (198, 243, 5.5), (220, 239.4, 6.5), (243, 236, 12))
    # airtime over the low houses, then the main road
    go((270, 232, 24), (298, 227, 33), (325, 219, 26), (348, 208.5, 20), (366, 196, 18), (378.5, 181, 15), (384.2, 167, 13))
    mark("loop1")
    loop(385.4, 154, 12.3, -88, 34, 7)
    go((394.2, 92, 12.8), (392.8, 76, 15.5), (388, 57, 22.5), (379.5, 32, 29.5), (371, 4, 28), (366, -28, 22), (366, -55, 25))
    go((358, -80, 30), (338, -95, 31), (312, -99, 25))
    mark("roll1")
    go((285, -97, 21), (255, -92, 22), (228, -88, 23))
    mark("roll1End")
    go((200, -86, 28), (172, -90, 34), (145, -101, 30), (121, -117, 20.5), (101, -124.5, 11.5))
    # canyon between the tower blocks
    mark("loop2")
    loop(82, -126.5, 8.5, 173, 30, 7)
    go((14, -126.5, 9.5), (0, -120.5, 11.5), (-13, -109, 15), (-19.5, -92, 22), (-18, -72, 31))
    # down the lane west of the school (never over the school grounds), then between the Seokmi blocks
    go((-13, -50, 33), (-10, -28, 27), (-9, -6, 16.5), (-10, 13, 10.5), (-16, 32, 9), (-31, 45, 9.5), (-51, 49.5, 12))
    go((-72, 54, 17), (-86, 66, 25), (-91, 86, 32), (-91, 106, 33), (-90, 127, 26))
    go((-87, 148, 15), (-76, 165, 9), (-58, 171, 7.5))
    mark("launch")
    go((-40, 169.5, 7), (-20, 167, 7), (0, 164.6, 7))
    mark("launchEnd")
    go((13, 163.2, 8.4), (26, 162, 14), (37, 161, 25), (46, 160, 38.5), (54, 159, 52), (63, 158, 62))
    # over the roof edge and down round the castle
    mark("topHat")
    go((74, 157, 66.5), (86, 155.8, 63), (98, 152.5, 53), (108.5, 144.5, 42), (113, 131, 33), (107.5, 118, 26), (95.5, 111.5, 19.5))
    go((84.5, 114.5, 13.8), (79.6, 123, 9.2), (79.7, 130.5, 7.3))


def main():
    route()
    n = len(P)
    pts = np.array(P + [P[0]])
    chord = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1) ** 0.8)])
    spl = CubicSpline(chord, pts, bc_type="periodic")
    fine = spl(np.linspace(0, chord[-1], 60000))
    seg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))])
    length = seg[-1]
    m = int(round(length / STEP))
    s = np.arange(m) * length / m
    ds = length / m
    pos = np.stack([np.interp(s, seg, fine[:, k]) for k in range(3)], 1)
    pos = gaussian_filter1d(pos, 2.0, axis=0, mode="wrap")
    at = np.interp(chord, np.linspace(0, chord[-1], 60000), seg)  # arc length of every control point
    marks = {k: float(at[i]) for k, i in MARK.items()}

    tan = np.roll(pos, -1, 0) - np.roll(pos, 1, 0)
    tan /= np.linalg.norm(tan, axis=1)[:, None]
    curve = gaussian_filter1d((np.roll(tan, -1, 0) - np.roll(tan, 1, 0)) / (2 * ds), 3, axis=0, mode="wrap")

    def inside(a, b):
        return (s >= marks[a]) & (s < marks[b])

    # speed: gravity, rolling and air drag; chain, magnets and trims where marked
    v = np.zeros(m)
    v[0] = 3.0
    stop = marks["station"] + 24.0  # front of the train when it waits
    for i in range(1, m):
        vv = v[i - 1] ** 2 - 2 * G * (pos[i, 1] - pos[i - 1, 1]) - 2 * ds * (0.10 + 0.00034 * v[i - 1] ** 2)
        u = math.sqrt(max(vv, 0))
        x = s[i]
        if x < marks["lift"]:
            u = 3.0 + 3.5 * x / marks["lift"]
        elif x < marks["crest"]:
            u = 6.5
        elif x < marks["drop"]:
            u = max(u, 6.5)
        elif marks["launch"] <= x < marks["launchEnd"]:
            w = (x - marks["launch"]) / (marks["launchEnd"] - marks["launch"])
            u = math.sqrt(v[i - 1] ** 2 + 2 * 17.0 * math.sin(math.pi * w) ** 2 * ds)
        u = max(u, 9.0 if x > marks["drop"] else 3.0)
        if x > marks["topHat"]:
            u = min(u, 20.0)
        v[i] = u
    # brakes into the station: 7 m/s2 back from the end
    lim = 3.0
    for i in range(m - 1, 0, -1):
        lim = math.sqrt(lim**2 + 2 * 7.0 * ds)
        if s[i] < marks["topHat"]:
            break
        v[i] = min(v[i], lim)
    v = gaussian_filter1d(v, 4, mode="wrap")

    # up: lean into bends; inside loops towards the middle of the loop
    side_acc = curve * (v**2)[:, None]
    side_acc[:, 1] = 0
    # the car's right side stays level even where the track climbs straight up
    flat = gaussian_filter1d(tan * np.array([1, 0, 1]), 9, axis=0, mode="wrap")
    flat /= np.linalg.norm(flat, axis=1)[:, None]
    level = np.stack([-flat[:, 2], np.zeros(m), flat[:, 0]], 1)
    level -= tan * (level * tan).sum(1)[:, None]
    level /= np.linalg.norm(level, axis=1)[:, None]
    lean = np.clip(np.arctan2((side_acc * level).sum(1) * 0.8, G), -math.radians(60), math.radians(60))
    lean = gaussian_filter1d(lean, 9, mode="wrap")
    up = (np.cross(level, tan) * np.cos(lean)[:, None] + level * np.sin(lean)[:, None]) * G
    loops = {}
    idx = sorted(UPS)
    groups = [[idx[0]]]
    for i in idx[1:]:
        groups[-1].append(i) if i == groups[-1][-1] + 1 else groups.append([i])
    for g in groups:
        a, b = at[g[0]], at[g[-1]]
        w = (s >= a) & (s <= b)
        for k in range(3):
            up[w, k] = np.interp(s[w], at[g], [UPS[i][k] * 30 for i in g])
        loops[g[0]] = (a, b)
    up -= tan * (up * tan).sum(1)[:, None]
    up /= np.linalg.norm(up, axis=1)[:, None]
    up = gaussian_filter1d(up, 5, axis=0, mode="wrap")
    up -= tan * (up * tan).sum(1)[:, None]
    up /= np.linalg.norm(up, axis=1)[:, None]
    # two slow barrel rolls over the shops
    a, b = marks["roll1"], marks["roll1End"]
    w = (s >= a) & (s <= b)
    q = (s[w] - a) / (b - a)
    ang = 2 * math.pi * q * q * (3 - 2 * q)
    right = np.cross(tan[w], up[w])
    # turn about a line 1.1 m above the track so that riders stay on a straight path
    old = up[w].copy()
    up[w] = old * np.cos(ang)[:, None] + right * np.sin(ang)[:, None]
    pos[w] += (old - up[w]) * 1.1

    g_force = np.linalg.norm(side_acc * 0 + curve * (v**2)[:, None] + np.array([0, G, 0]), axis=1) / G
    t = float((ds / v).sum())
    print(f"length {length:.0f} m, ride {t:.0f} s, top speed {v.max()*3.6:.0f} km/h, max {g_force.max():.1f} g at "
          f"{pos[g_force.argmax()].round()}, height {pos[:,1].min():.1f}..{pos[:,1].max():.1f}, points {n}")
    print({k: round(x) for k, x in marks.items()})
    for i in np.where((g_force > 5) & (np.roll(g_force, 1) <= 5))[0]:
        print("  over 5 g at", pos[i].round(), f"v {v[i]:.0f}")

    keep = np.arange(0, m, 2)
    rows = []
    for i in keep:
        rows.append(",".join(f"{c:.2f}" for c in pos[i]) + "," + ",".join(f"{c:.3f}" for c in up[i]) + f",{v[i]:.2f}")
    text = "--!strict\n-- 생성 파일: scripts/coaster_path.py 가 만든다. 직접 고치지 않는다.\n"
    text += "-- rows: x,y,z,upX,upY,upZ,speed (m, m/s)\nreturn {\n"
    text += f"\tlength = {length:.3f},\n\tmarks = {{\n"
    for k, x in marks.items():
        text += f"\t\t{k} = {x:.2f},\n"
    text += "\t},\n\tloops = {\n"
    for a, b in loops.values():
        text += f"\t\t{{ {a:.2f}, {b:.2f} }},\n"
    text += "\t},\n\trows = [[\n" + "\n".join(rows) + "\n]],\n}\n"
    OUT.write_text(text, encoding="utf-8", newline="\n")
    print(len(rows), "rows ->", OUT.name, len(text) // 1024, "KB")

    if len(sys.argv) > 2:
        check(np.load(sys.argv[1]), sys.argv[2], pos, s)


def check(H, picture, pos, s):
    from PIL import Image, ImageDraw

    k = 8
    im = Image.new("RGB", (H.shape[1] * k, H.shape[0] * k))
    d = ImageDraw.Draw(im)
    cols = [(1, (60, 60, 60)), (4, (90, 110, 90)), (8, (60, 100, 150)), (14, (60, 140, 140)), (20, (160, 140, 60)),
            (30, (170, 100, 30)), (99, (150, 50, 50))]
    for j in range(H.shape[0]):
        for i in range(H.shape[1]):
            d.rectangle([i * k, j * k, i * k + k - 1, j * k + k - 1], fill=next(c for h, c in cols if H[j, i] < h))
    bad = []
    for p, x in zip(pos, s):
        i, j = (p[0] + 254) / 4, (p[2] + 256) / 4
        lo_i, lo_j = int(round(i)), int(round(j))
        top = H[max(0, lo_j - 1):lo_j + 2, max(0, lo_i - 1):lo_i + 2].max()
        hit = top > 2 and p[1] < top + 2.5
        X, Y = i * k + 4, j * k + 4
        d.ellipse([X - 3, Y - 3, X + 3, Y + 3], fill=(255, 0, 255) if hit else (255, 255, 255))
        if int(x) % 50 == 0:
            d.text((X + 5, Y - 5), f"{int(x)}:{p[1]:.0f}", fill=(255, 255, 0))
        if hit:
            bad.append((round(x), *p.round().astype(int).tolist(), int(top)))
    im.save(picture)
    last = -99
    for b in bad:
        if b[0] > last + 6:
            print("  low over roof: s,x,y,z,roof", b)
        last = b[0]


if __name__ == "__main__":
    main()
