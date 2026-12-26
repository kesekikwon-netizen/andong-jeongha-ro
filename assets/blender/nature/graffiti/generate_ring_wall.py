#!/usr/bin/env python3
"""방벽 전체를 두르는 400 m 연속 그라피티(좌우 끝이 이어진다).

붓(글자·분무·흘러내림·하회탈·호랑이·학)은 generate_wildstyle_wall.py 의 것을 쓰고, 배치만 새로 한다.
출력: strips/ring_400m.png (8192 x 1720, 20.48 px/m, 높이 -2..82 m)
"""

from pathlib import Path

import numpy as np
from PIL import Image

import generate_wildstyle_wall as g

PX = 20.48
W, H = 8192, 1720
OUT = Path(__file__).resolve().parent / "strips" / "ring_400m.png"

FILLS = [
    [(0.0, (52, 236, 250)), (0.45, (42, 214, 190)), (1.0, (196, 250, 92))],
    [(0.0, (255, 214, 60)), (0.48, (255, 110, 66)), (1.0, (230, 42, 128))],
    [(0.0, (170, 110, 250)), (0.45, (70, 132, 250)), (1.0, (70, 226, 250))],
    [(0.0, (250, 64, 158)), (0.4, (252, 112, 58)), (1.0, (255, 236, 110))],
    [(0.0, (222, 250, 76)), (0.45, (62, 226, 116)), (1.0, (26, 176, 172))],
    [(0.0, (250, 250, 252)), (0.5, (176, 192, 206)), (1.0, (92, 110, 134))],
    [(0.0, (255, 236, 70)), (0.45, (252, 128, 36)), (1.0, (196, 30, 66))],
    [(0.0, (250, 190, 220)), (0.5, (236, 92, 160)), (1.0, (120, 44, 160))],
]
SHADOWS = [
    [(0.0, (34, 38, 104)), (1.0, (14, 14, 42))],
    [(0.0, (86, 22, 74)), (1.0, (36, 12, 46))],
    [(0.0, (24, 58, 72)), (1.0, (12, 24, 38))],
    [(0.0, (96, 34, 26)), (1.0, (40, 14, 18))],
]
GLOWS = [(255, 62, 152), (62, 248, 232), (244, 250, 70), (92, 255, 198), (255, 150, 60), (250, 250, 250)]
OUTLINE = (14, 15, 24)


def wrapped(cx, half, draw):
    """좌우 끝에 걸치는 조각은 반대쪽에도 똑같이 그려 이음매를 없앤다."""
    for off in (0, -W, W):
        if cx + off + half > 0 and cx + off - half < W:
            draw(cx + off)


def piece(canvas, word, cx, cy, lw, lh, style, k, seed, tilt, small=False, alpha=1.0):
    half = lw * len(word) * 0.6 + lh + 80

    def draw(x):
        g.render_graffiti_piece(
            canvas, word, cx=x, cy=cy, letter_w=lw, letter_h=lh, style=style,
            fill_stops=FILLS[k % len(FILLS)], extrude_stops=SHADOWS[k % len(SHADOWS)],
            forcefield_col=GLOWS[(k * 5 + 1) % len(GLOWS)], outline_col=OUTLINE,
            rng=np.random.default_rng(seed), tilt_deg=tilt, overlap=0.16,
            extrude_vec=(lh * 0.085, lh * 0.095),
            outline_px=max(4, int(lh * 0.034)), forcefield_px=max(4, int(lh * 0.052)),
            aura_col=None if small else GLOWS[(k * 5 + 1) % len(GLOWS)],
            drips=6 if small else 20, fill_pattern=("wave", "bubbles", "shards")[k % 3] if not small else "none",
            wild_arrows=style == "wild", alpha_mult=alpha)

    wrapped(cx, half, draw)


def main():
    rng = np.random.default_rng(20260501)
    g.W, g.H = 2048, H
    cols, grains = zip(*(g.build_concrete_wall(np.random.default_rng(90 + i)) for i in range(4)))
    canvas, grain = np.hstack(cols).astype(np.float32), np.hstack(grains)
    g.W = W

    for i in range(34):  # 오래된 롤러 덧칠
        g.draw_roller_patch(canvas, float(rng.uniform(260, W - 260)), float(rng.uniform(150, H - 260)),
                            float(rng.uniform(320, 620)), float(rng.uniform(180, 380)),
                            tuple(int(c) for c in rng.integers(76, 150, 3)), 0.32, rng, angle_deg=float(rng.uniform(-6, 6)))
    n = 0
    for i in range(16):  # 덧칠 아래로 비치는 옛 그림
        piece(canvas, ["안동", "NDK", "낙동", "강남", "JH", "봄"][i % 6], rng.uniform(0, W), rng.uniform(200, 1300),
              170, 180, "bubble", 5, 700 + i, rng.uniform(-10, 10), small=True, alpha=0.4)
    for i in range(44):
        g.draw_spray_cloud(canvas, float(rng.uniform(300, W - 300)), float(rng.uniform(160, H - 220)),
                           float(rng.uniform(200, 420)), float(rng.uniform(120, 240)), GLOWS[i % 5], 0.30, rng,
                           angle_deg=float(rng.uniform(-14, 14)), speckle=0.35)

    # 큰 글자 네 줄: 위에서 아래로, 앞줄이 뒷줄을 덮는다
    rows = [
        (300, (300, 360), ["정하동", "강남", "ANDONG", "하회", "안동", "낙동"]),
        (700, (330, 410), ["안동", "JEONGHA", "정하동", "봄", "강남", "하회"]),
        (1060, (270, 340), ["하회", "ANDONG", "낙동", "정하동", "JEONGHA", "안동"]),
        (1330, (190, 240), ["강남", "NDK", "봄", "안동", "JH84", "정하", "낙동", "G1G"]),
    ]
    chars = [(0, 900, "mask"), (0, 3900, "crane"), (0, 6700, "tiger"), (1, 2300, "tiger"), (1, 5200, "mask"), (2, 7500, "crane")]
    for r, (cy, (h0, h1), words) in enumerate(rows):
        for rr, cx, kind in chars:
            if rr != r:
                continue
            y = cy - 120
            s = 1.25
            if kind == "mask":
                g.draw_hahoe_mask_and_can(canvas, cx=cx, cy=y, scale=s, rng=rng, part="full")
            elif kind == "tiger":
                g.draw_korean_tiger(canvas, cx=cx, cy=y, scale=s, rng=rng, part="full")
            else:
                g.draw_korean_crane(canvas, cx=cx, cy=y, scale=s, rng=rng, part="full")
        x, i = float(rng.uniform(0, 300)), r
        start = x
        while x < start + W - 380:
            word = words[i % len(words)]
            lh = float(rng.uniform(h0, h1))
            lw = lh * (0.62 if word.isascii() else 0.90)
            width = lw * (1 + (len(word) - 1) * 0.84)
            blocked = any(rr == r and abs((x + width / 2) - cx) < width / 2 + 170 for rr, cx, _ in chars)
            if blocked:
                x += 120
                continue
            piece(canvas, word, (x + width / 2) % W, cy + rng.uniform(-45, 45), lw, lh,
                  "bubble" if n % 3 == 1 else "wild", n * 3 + r, 1000 + n, rng.uniform(-7, 7))
            x += width * 0.98 + rng.uniform(10, 90)
            i += 1
            n += 1
    for i in range(40):
        g.draw_graffiti_star(canvas, float(rng.uniform(60, W - 60)), float(rng.uniform(120, 1420)), float(rng.uniform(24, 44)),
                             float(rng.uniform(10, 18)), GLOWS[i % len(GLOWS)], OUTLINE, points=5, angle_deg=float(rng.uniform(-30, 30)))

    # 눈높이(0..10 m): 빠르게 그린 글자와 손글씨
    for i in range(60):
        lh = float(rng.uniform(78, 126))
        word = ["JH", "낙동", "NDK", "봄", "G1G", "안동", "하회", "강남", "JH84", "정하"][i % 10]
        piece(canvas, word, (i * W / 60 + rng.uniform(-30, 30)) % W, 1590 + rng.uniform(-50, 40),
              lh * (0.72 if word.isascii() else 0.92), lh, "bubble", int(rng.integers(0, 8)), 3000 + i, rng.uniform(-9, 9), small=True)
    tag_cols = [(255, 252, 240), (255, 76, 152), (255, 238, 68), (74, 248, 236), (162, 255, 74), (20, 20, 26)]
    for i in range(80):
        g.draw_handstyle_tag(canvas, ["JH84", "안동크루", "NDK", "봄5월", "G1G", "낙동"][i % 6], float(rng.uniform(140, W - 140)),
                             float(rng.uniform(1470, 1650)), 40, 54, tag_cols[i % 6], rng, angle_deg=float(rng.uniform(-11, 11)),
                             stroke_w=6.0, outline_col=None, add_underline=i % 2 == 0)
    for i in range(120):
        g.draw_spray_splatter(canvas, float(rng.uniform(40, W - 40)), float(rng.uniform(100, 1690)), float(rng.uniform(24, 70)),
                              GLOWS[i % len(GLOWS)], int(rng.integers(14, 34)), rng, 0.72)
    canvas = canvas * (1.0 + grain[:, :, None] * 0.10)
    OUT.parent.mkdir(exist_ok=True)
    Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8)).save(OUT)
    print("saved", OUT.name, n, "large pieces")


if __name__ == "__main__":
    main()
