#!/usr/bin/env py -3
"""Generate 14 original Andong & Jeongha-dong graffiti mural PNGs (1024x512) + SHA-256 manifest.

Owner order: owner_barrier_graffiti ("방벽은 Graffiti로").
Season: 2026-05-w1 (first week of May, clear weather, fresh spring colors).
Rules: 100% original procedural artwork, family/school-friendly (beside Andong Gangnam Elementary
School), no real artist tags, no brands/logos, matte painted concrete finish.

Outputs:
  assets/blender/nature/graffiti/png/01_hahoe_mask.png .. 14_river_koi_lotus.png
  assets/blender/nature/graffiti/manifest.json
"""

from __future__ import annotations

import hashlib
import json
import math
import os
import random
from pathlib import Path
from typing import Callable, Iterable, Sequence

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT_W, OUT_H = 1024, 512
SCALE = 2  # 2x supersampling -> crisp LANCZOS anti-aliased curves & Hangul
W, H = OUT_W * SCALE, OUT_H * SCALE

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[3]
PNG_DIR = HERE / "png"
MANIFEST_PATH = HERE / "manifest.json"

FONT_CANDIDATES = [
    r"C:\Windows\Fonts\malgunbd.ttf",
    r"C:\Windows\Fonts\NotoSansKR-VF.ttf",
    r"C:\Windows\Fonts\NanumGothic.ttf",
    r"C:\Windows\Fonts\malgun.ttf",
]


def find_korean_font() -> str:
    for path in FONT_CANDIDATES:
        if os.path.exists(path):
            return path
    raise FileNotFoundError("No Korean TTF font found in C:\\Windows\\Fonts")


FONT_PATH = find_korean_font()


def load_font(px: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_PATH, max(12, int(px)))


def lerp_rgb(c0: tuple[int, int, int], c1: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(c0[0] + (c1[0] - c0[0]) * t),
        int(c0[1] + (c1[1] - c0[1]) * t),
        int(c0[2] + (c1[2] - c0[2]) * t),
    )


def cubic_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    steps: int = 48,
) -> list[tuple[float, float]]:
    pts: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1.0 - t
        x = (
            mt * mt * mt * p0[0]
            + 3 * mt * mt * t * p1[0]
            + 3 * mt * t * t * p2[0]
            + t * t * t * p3[0]
        )
        y = (
            mt * mt * mt * p0[1]
            + 3 * mt * mt * t * p1[1]
            + 3 * mt * t * t * p2[1]
            + t * t * t * p3[1]
        )
        pts.append((x, y))
    return pts


def resample_polyline(
    pts: Sequence[tuple[float, float]], spacing: float = 3.5
) -> list[tuple[float, float]]:
    """Resample a polyline at uniform arc-length spacing for razor-smooth strokes."""
    if len(pts) < 2:
        return list(pts)
    out = [pts[0]]
    acc = 0.0
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        dx, dy = x1 - x0, y1 - y0
        seg = math.hypot(dx, dy)
        if seg < 1e-6:
            continue
        pos = spacing - acc
        while pos <= seg:
            t = pos / seg
            out.append((x0 + dx * t, y0 + dy * t))
            pos += spacing
        acc = seg - (pos - spacing)
    if out[-1] != pts[-1]:
        out.append(pts[-1])
    return out


def draw_variable_ribbon(
    draw: ImageDraw.ImageDraw,
    pts: Sequence[tuple[float, float]],
    w_start: float,
    w_mid: float,
    w_end: float,
    color_start: tuple[int, int, int],
    color_end: tuple[int, int, int],
    alpha: int = 255,
    outline: tuple[int, int, int, int] | None = None,
) -> None:
    dense_pts = resample_polyline(pts, spacing=3.0)
    n = len(dense_pts)
    if n < 2:
        return
    if outline is not None:
        for i in range(n):
            t = i / (n - 1)
            rad = (w_start * (1 - t) + w_end * t) * 0.5 + w_mid * math.sin(math.pi * t) * 0.5 + 5
            x, y = dense_pts[i]
            draw.ellipse((x - rad, y - rad, x + rad, y + rad), fill=outline)
    for i in range(n):
        t = i / (n - 1)
        rad = (w_start * (1 - t) + w_end * t) * 0.5 + w_mid * math.sin(math.pi * t) * 0.5
        col = lerp_rgb(color_start, color_end, t) + (alpha,)
        x, y = dense_pts[i]
        draw.ellipse((x - rad, y - rad, x + rad, y + rad), fill=col)


def make_gradient_rect(
    w: int,
    h: int,
    c0: tuple[int, int, int],
    c1: tuple[int, int, int],
    vertical: bool = True,
    c_mid: tuple[int, int, int] | None = None,
) -> Image.Image:
    strip_size = (1, h) if vertical else (w, 1)
    strip = Image.new("RGBA", strip_size)
    px = strip.load()
    length = h if vertical else w
    for i in range(length):
        t = i / max(1, length - 1)
        if c_mid is not None:
            col = lerp_rgb(c0, c_mid, t * 2) if t < 0.5 else lerp_rgb(c_mid, c1, (t - 0.5) * 2)
        else:
            col = lerp_rgb(c0, c1, t)
        if vertical:
            px[0, i] = col + (255,)
        else:
            px[i, 0] = col + (255,)
    return strip.resize((w, h), Image.Resampling.BILINEAR)


def make_concrete_substrate(seed: int) -> tuple[Image.Image, Image.Image]:
    """Build warm weathered concrete wall base + subtle grain map for matte paint blend."""
    rng = random.Random(seed * 997 + 13)
    base = Image.new("RGBA", (W, H), (190, 188, 182, 255))

    # Multi-scale low-res noise stretched smoothly for natural concrete mottling
    low_w, low_h = 160, 80
    grain_low = Image.new("L", (low_w, low_h))
    gpx = grain_low.load()
    for y in range(low_h):
        for x in range(low_w):
            gpx[x, y] = int(218 + rng.randint(-28, 28))
    grain = grain_low.resize((W, H), Image.Resampling.BILINEAR)

    fine_w, fine_h = 512, 256
    fine_low = Image.new("L", (fine_w, fine_h))
    fpx = fine_low.load()
    for y in range(fine_h):
        for x in range(fine_w):
            fpx[x, y] = int(238 + rng.randint(-18, 17))
    fine = fine_low.resize((W, H), Image.Resampling.NEAREST)
    combined_grain = ImageChops.multiply(grain, fine)

    base_rgb = ImageChops.multiply(base.convert("RGB"), combined_grain.convert("RGB"))
    base = base_rgb.convert("RGBA")

    # Precast concrete panel vertical & horizontal seams
    d = ImageDraw.Draw(base)
    for frac in (0.25, 0.50, 0.75):
        sx = int(W * frac)
        d.line([(sx, 0), (sx, H)], fill=(122, 120, 114, 180), width=5)
        d.line([(sx + 5, 0), (sx + 5, H)], fill=(222, 220, 214, 150), width=3)
    for frac in (0.33, 0.67):
        sy = int(H * frac)
        d.line([(0, sy), (W, sy)], fill=(134, 132, 126, 130), width=4)
    return base, combined_grain


def apply_weathering_and_concrete_texture(
    img: Image.Image, grain: Image.Image, seed: int
) -> Image.Image:
    """Blend concrete grain into matte paint and add subtle rain-runoff weather streaks."""
    rng = random.Random(seed * 733 + 51)
    # 1) Subtle matte concrete grain over the painted mural (preserves bright spring colors)
    grain_rgb = grain.convert("RGB")
    soft_grain = Image.blend(Image.new("RGB", (W, H), (255, 255, 255)), grain_rgb, 0.24)
    painted = ImageChops.multiply(img.convert("RGB"), soft_grain).convert("RGBA")

    # 2) Subtle precast concrete joint shadow showing through paint
    seam_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(seam_layer)
    for frac in (0.25, 0.50, 0.75):
        sx = int(W * frac)
        sd.line([(sx, 0), (sx, H)], fill=(58, 56, 52, 72), width=4)
        sd.line([(sx + 4, 0), (sx + 4, H)], fill=(238, 236, 228, 42), width=2)

    # 3) Soft mineral rain streaks descending from top coping
    stain_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    std = ImageDraw.Draw(stain_layer)
    for _ in range(18):
        sx = rng.randint(40, W - 40)
        sw = rng.randint(14, 42)
        sh = rng.randint(110, 340)
        for seg in range(12):
            t0 = seg / 12
            t1 = (seg + 1) / 12
            a = int(42 * (1.0 - t0) ** 1.4)
            std.rectangle(
                [sx, int(sh * t0), sx + sw, int(sh * t1)],
                fill=(112, 108, 100, a),
            )
    stain_layer = stain_layer.filter(ImageFilter.GaussianBlur(radius=9))
    out = Image.alpha_composite(painted, seam_layer)
    out = Image.alpha_composite(out, stain_layer)
    return out


def add_spray_halo(
    img: Image.Image,
    bbox: tuple[int, int, int, int],
    color: tuple[int, int, int],
    alpha: int = 120,
    blur: int = 28,
) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse(bbox, fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius=blur))
    return Image.alpha_composite(img, layer)


def add_spray_splatter(
    draw: ImageDraw.ImageDraw,
    rng: random.Random,
    colors: Sequence[tuple[int, int, int]],
    count: int = 140,
    region: tuple[int, int, int, int] = (40, 40, W - 40, H - 40),
) -> None:
    x0, y0, x1, y1 = region
    for _ in range(count):
        cx = rng.randint(x0, x1)
        cy = rng.randint(y0, y1)
        r = rng.choices([2, 3, 5, 8, 13], weights=[35, 30, 20, 10, 5])[0]
        col = rng.choice(colors) + (rng.randint(145, 240),)
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=col)


def draw_drips(
    draw: ImageDraw.ImageDraw,
    rng: random.Random,
    xs: Iterable[int],
    y_start: int,
    color: tuple[int, int, int],
    outline: tuple[int, int, int] | None = None,
    min_len: int = 36,
    max_len: int = 135,
) -> None:
    for x in xs:
        length = rng.randint(min_len, max_len)
        w = rng.randint(9, 18)
        if outline is not None:
            draw.rounded_rectangle(
                [x - w // 2 - 3, y_start - 4, x + w // 2 + 3, y_start + length + 3],
                radius=w // 2 + 3,
                fill=outline + (255,),
            )
        draw.rounded_rectangle(
            [x - w // 2, y_start, x + w // 2, y_start + length],
            radius=w // 2,
            fill=color + (255,),
        )
        # Teardrop tip
        r = w // 2 + 2
        draw.ellipse(
            [x - r, y_start + length - r, x + r, y_start + length + r],
            fill=color + (255,),
        )


def draw_graffiti_hangul(
    img: Image.Image,
    text: str,
    pos: tuple[int, int],
    font_px: int,
    fill_top: tuple[int, int, int],
    fill_bot: tuple[int, int, int],
    outline: tuple[int, int, int],
    shadow: tuple[int, int, int] = (24, 28, 36),
    angle: float = 0.0,
    stroke_w: int = 16,
    extrude: int = 18,
    drips: bool = True,
    seed: int = 1,
) -> Image.Image:
    """Render bold 3D-extruded gradient Korean Hangul graffiti lettering with drips."""
    rng = random.Random(seed * 419 + len(text))
    font = load_font(font_px)
    pad = 180
    tmp_d = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    bbox = tmp_d.textbbox((0, 0), text, font=font, stroke_width=stroke_w)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    cw = tw + pad * 2
    ch = th + pad * 2 + (140 if drips else 0)

    tile = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    ox, oy = pad - bbox[0], pad - bbox[1]

    # 1) Glyph interior mask first so drips attach directly to actual bottom letter strokes
    mask = Image.new("L", (cw, ch), 0)
    md = ImageDraw.Draw(mask)
    md.text((ox, oy), text, font=font, fill=255)

    # 2) 3D drop extrusion
    for step in range(extrude, 0, -2):
        td.text(
            (ox + step, oy + int(step * 1.15)),
            text,
            font=font,
            fill=shadow + (255,),
            stroke_width=stroke_w + 3,
            stroke_fill=shadow + (255,),
        )

    # 3) Paint drips attached directly to the lowest inked pixel of each glyph column
    if drips:
        mpx = mask.load()
        cand_count = max(6, len(text) * 3)
        for i in range(cand_count):
            dx = pad + int(tw * (i + 0.5) / cand_count)
            dx = max(1, min(cw - 2, dx))
            lowest_y = -1
            for scan_y in range(min(ch - 1, pad + th + 20), max(0, pad - 10), -2):
                if mpx[dx, scan_y] > 180:
                    lowest_y = scan_y
                    break
            if lowest_y > 0:
                draw_drips(td, rng, [dx], lowest_y - 4, fill_bot, outline, 32, 118)

    # 4) Heavy dark outline
    td.text(
        (ox, oy),
        text,
        font=font,
        fill=outline + (255,),
        stroke_width=stroke_w,
        stroke_fill=outline + (255,),
    )

    # 5) Vertical gradient fill masked to glyph interior
    grad = make_gradient_rect(cw, ch, fill_top, fill_bot, vertical=True)
    tile.paste(grad, (0, 0), mask)

    # 5) Crisp top-left spray highlight
    hi = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    hd.text((ox - 3, oy - 3), text, font=font, fill=(255, 252, 240, 95))
    hi_clipped = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    hi_clipped.paste(hi, (0, 0), mask)
    tile = Image.alpha_composite(tile, hi_clipped)

    if abs(angle) > 0.1:
        tile = tile.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)

    px = pos[0] - tile.width // 2
    py = pos[1] - tile.height // 2
    img.alpha_composite(tile, (px, py))
    return img


def paste_panel_backdrop(
    img: Image.Image,
    c0: tuple[int, int, int],
    c1: tuple[int, int, int],
    c_mid: tuple[int, int, int] | None = None,
    vertical: bool = False,
    margin: int = 34,
) -> Image.Image:
    gw, gh = W - margin * 2, H - margin * 2
    grad = make_gradient_rect(gw, gh, c0, c1, vertical=vertical, c_mid=c_mid)
    mask = Image.new("L", (gw, gh), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, gw - 1, gh - 1], radius=28, fill=242)
    img.paste(grad, (margin, margin), mask)
    return img


# ==============================================================================
# 14 Original Andong & Jeongha-dong Mural Painters
# ==============================================================================


def paint_01_hahoe_mask(img: Image.Image, rng: random.Random) -> Image.Image:
    # Split pop-art backdrop: spring coral left, river teal right
    left = make_gradient_rect(W // 2, H - 64, (238, 108, 86), (248, 182, 102), vertical=True)
    right = make_gradient_rect(W // 2, H - 64, (44, 148, 156), (92, 192, 168), vertical=True)
    img.paste(left, (32, 32))
    img.paste(right, (W // 2, 32))
    d = ImageDraw.Draw(img)
    # Pop-art sunburst diagonal bands
    for i in range(6):
        x = 60 + i * 330
        d.polygon([(x, 32), (x + 110, 32), (x - 40, H - 32), (x - 150, H - 32)], fill=(252, 238, 182, 52))
    img = add_spray_halo(img, (280, 90, 1080, 920), (255, 224, 128), 110, 36)
    d = ImageDraw.Draw(img)

    # Yangban Hahoe Mask (carved warm ochre wood)
    cx, cy = 690, 495
    # Outer shadow + wooden face
    d.ellipse((cx - 292, cy - 355, cx + 308, cy + 305), fill=(36, 24, 20, 255))
    d.ellipse((cx - 280, cy - 345, cx + 280, cy + 285), fill=(224, 166, 98, 255), outline=(42, 26, 20, 255), width=16)
    # Sculpted shading inside cheeks & forehead
    d.ellipse((cx - 235, cy - 295, cx + 195, cy + 165), fill=(238, 188, 122, 160))
    # Separate hinged laughing chin of Yangban mask
    d.rounded_rectangle(
        (cx - 190, cy + 145, cx + 190, cy + 365),
        radius=90,
        fill=(212, 148, 82, 255),
        outline=(42, 26, 20, 255),
        width=16,
    )
    # Coral pop-art cheek circles
    d.ellipse((cx - 210, cy - 10, cx - 90, cy + 110), fill=(236, 96, 82, 195))
    d.ellipse((cx + 90, cy - 10, cx + 210, cy + 110), fill=(236, 96, 82, 195))

    # Expressive curved eyebrows, laughing crescent eyes, carved nose, wide joyful smile
    ink = (34, 22, 18)
    for sign in (-1, 1):
        brow = cubic_bezier(
            (cx + sign * 215, cy - 140),
            (cx + sign * 155, cy - 235),
            (cx + sign * 75, cy - 225),
            (cx + sign * 35, cy - 165),
        )
        draw_variable_ribbon(d, brow, 16, 22, 14, ink, ink)
        eye = cubic_bezier(
            (cx + sign * 195, cy - 62),
            (cx + sign * 145, cy - 135),
            (cx + sign * 75, cy - 135),
            (cx + sign * 42, cy - 58),
        )
        draw_variable_ribbon(d, eye, 14, 16, 12, ink, ink)
    # Carved wooden nose
    nose = cubic_bezier((cx, cy - 135), (cx - 18, cy - 20), (cx - 32, cy + 45), (cx + 12, cy + 68))
    draw_variable_ribbon(d, nose, 16, 18, 22, (148, 84, 46), (112, 62, 34), outline=(38, 24, 18, 255))
    d.arc((cx - 54, cy + 18, cx + 54, cy + 92), 15, 165, fill=ink + (255,), width=14)
    # Joyful wide Hahoe smile
    smile = cubic_bezier(
        (cx - 188, cy + 135),
        (cx - 96, cy + 255),
        (cx + 96, cy + 255),
        (cx + 188, cy + 135),
    )
    draw_variable_ribbon(d, smile, 18, 26, 18, ink, ink)
    # Carved laugh wrinkles
    for sign in (-1, 1):
        wr = cubic_bezier(
            (cx + sign * 212, cy + 48),
            (cx + sign * 238, cy + 102),
            (cx + sign * 224, cy + 165),
            (cx + sign * 176, cy + 205),
        )
        draw_variable_ribbon(d, wr, 8, 8, 6, (118, 66, 38), (92, 48, 28))

    # Secondary pop-art halftone corner dots & bold "하회" throw-up
    add_spray_splatter(d, rng, [(252, 236, 148), (238, 102, 82), (48, 168, 164), (255, 250, 238)], 170)
    img = draw_graffiti_hangul(
        img,
        "하회",
        (1470, 460),
        290,
        (255, 248, 186),
        (246, 188, 72),
        (30, 26, 36),
        angle=-6,
        stroke_w=18,
        extrude=20,
        drips=True,
        seed=1,
    )
    return img


def paint_02_nakdong_river(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (204, 238, 234), (112, 194, 214), (168, 226, 222), vertical=True)
    d = ImageDraw.Draw(img)
    # Fresh May green riverside hills
    d.ellipse((-120, 60, 1180, 560), fill=(116, 178, 94, 255))
    d.ellipse((860, 80, 2180, 580), fill=(92, 156, 82, 255))
    d.ellipse((280, 140, 1640, 620), fill=(138, 194, 104, 220))

    # Sweeping turquoise & cobalt Nakdong river wave ribbons
    specs = [
        (430, 130, 96, (26, 102, 158), (44, 168, 186)),
        (585, -120, 108, (36, 158, 182), (104, 214, 196)),
        (745, 110, 102, (20, 82, 138), (52, 146, 192)),
        (885, -80, 74, (32, 126, 168), (82, 196, 198)),
    ]
    for base_y, amp, thick, c0, c1 in specs:
        pts1 = cubic_bezier((24, base_y), (360, base_y + amp), (680, base_y - amp), (1024, base_y))
        pts2 = cubic_bezier((1024, base_y), (1360, base_y + amp), (1680, base_y - amp), (2024, base_y))
        draw_variable_ribbon(d, pts1 + pts2[1:], thick, thick * 0.45, thick, c0, c1, outline=(20, 56, 94, 160))

    # Crisp white foam crest swirls
    for offset_y, amp in ((495, 90), (650, -90), (805, 75)):
        pts1 = cubic_bezier((40, offset_y), (380, offset_y + amp), (700, offset_y - amp), (1024, offset_y))
        pts2 = cubic_bezier((1024, offset_y), (1360, offset_y + amp), (1680, offset_y - amp), (2008, offset_y))
        draw_variable_ribbon(d, pts1 + pts2[1:], 14, 16, 12, (244, 252, 254), (192, 244, 242))

    add_spray_splatter(d, rng, [(244, 252, 254), (96, 216, 198), (246, 214, 114)], 180)
    img = draw_graffiti_hangul(
        img,
        "낙동",
        (660, 440),
        310,
        (252, 254, 255),
        (166, 236, 244),
        (18, 62, 108),
        angle=-4,
        stroke_w=18,
        extrude=22,
        drips=True,
        seed=2,
    )
    return img


def paint_03_woryeonggyo_bridge(img: Image.Image, rng: random.Random) -> Image.Image:
    # May twilight lavender-apricot-gold sky & deep river teal water
    sky = make_gradient_rect(W - 64, int(H * 0.60), (112, 108, 164), (246, 212, 152), vertical=True, c_mid=(214, 156, 134))
    water = make_gradient_rect(W - 64, int(H * 0.34), (42, 92, 124), (78, 152, 162), vertical=True)
    img.paste(sky, (32, 32))
    img.paste(water, (32, 32 + sky.height))

    # Luminous matte pale cream moon
    img = add_spray_halo(img, (1290, 90, 1740, 540), (254, 234, 174), 115, 38)
    d = ImageDraw.Draw(img)
    d.ellipse((1365, 145, 1665, 445), fill=(252, 242, 198, 255), outline=(232, 192, 116, 255), width=10)

    # Distant silhouettes of Andong lakeside hills
    d.polygon([(32, 645), (360, 505), (760, 580), (1180, 495), (1640, 560), (2016, 480), (2016, 650), (32, 650)], fill=(78, 86, 118, 190))

    # Central octagonal Wolyeongjeong pavilion
    px = 980
    d.rectangle((px - 108, 445, px + 108, 595), fill=(154, 102, 66, 255), outline=(72, 44, 34, 255), width=9)
    for col_x in (px - 76, px - 26, px + 26, px + 76):
        d.rectangle((col_x - 8, 455, col_x + 8, 590), fill=(92, 54, 38, 255))
    # Double upturned traditional pavilion roofs
    d.polygon([(px - 185, 462), (px - 135, 398), (px + 135, 398), (px + 185, 462)], fill=(78, 52, 46, 255))
    d.polygon([(px - 135, 398), (px, 318), (px + 135, 398)], fill=(96, 62, 50, 255))
    d.line([(px - 196, 458), (px, 438), (px + 196, 458)], fill=(214, 152, 86, 255), width=10)

    # Wooden bridge piers
    for bx in range(210, 1860, 220):
        d.rectangle((bx - 16, 595, bx + 16, 770), fill=(86, 56, 42, 255))
    # Lower wooden arch
    arch = cubic_bezier((340, 665), (680, 525), (1280, 525), (1620, 665))
    draw_variable_ribbon(d, arch, 22, 16, 22, (112, 68, 44), (112, 68, 44))
    # Main curved bridge deck & balustrade
    deck = cubic_bezier((40, 652), (560, 578), (1400, 578), (2008, 652))
    draw_variable_ribbon(d, deck, 34, 12, 34, (158, 98, 56), (202, 136, 76), outline=(66, 40, 30, 255))
    rail = cubic_bezier((40, 610), (560, 536), (1400, 536), (2008, 610))
    draw_variable_ribbon(d, rail, 10, 4, 10, (236, 188, 112), (236, 188, 112))

    # Golden moonlight reflection ripples on river
    for i in range(7):
        ry = 685 + i * 42
        rw = 230 - i * 24
        d.rounded_rectangle((1515 - rw, ry, 1515 + rw, ry + 18), radius=9, fill=(250, 226, 156, 210 - i * 22))
    for i in range(5):
        ry = 710 + i * 48
        d.rounded_rectangle((px - 140 + i * 16, ry, px + 140 - i * 16, ry + 14), radius=7, fill=(224, 174, 118, 150 - i * 20))

    add_spray_splatter(d, rng, [(252, 236, 176), (224, 166, 132), (104, 188, 194)], 110)
    img = draw_graffiti_hangul(
        img,
        "월영",
        (430, 290),
        245,
        (254, 244, 202),
        (238, 192, 114),
        (56, 42, 74),
        angle=-3,
        stroke_w=15,
        extrude=16,
        drips=True,
        seed=3,
    )
    return img


def paint_04_flying_cranes(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (112, 184, 216), (244, 236, 204), (178, 222, 222), vertical=True)
    img = add_spray_halo(img, (210, 120, 790, 700), (248, 204, 104), 120, 36)
    d = ImageDraw.Draw(img)
    # Warm golden-coral spring sun
    d.ellipse((280, 165, 710, 595), fill=(244, 186, 86, 255), outline=(232, 126, 82, 255), width=12)

    # Stylized traditional cloud puffs
    for cx, cy, rx, ry, col in (
        (360, 795, 310, 95, (250, 248, 240, 230)),
        (820, 855, 380, 105, (236, 246, 240, 235)),
        (1540, 810, 340, 96, (250, 248, 240, 225)),
        (1620, 205, 240, 68, (252, 250, 244, 210)),
    ):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col)

    def draw_crane(cx: float, cy: float, sc: float) -> None:
        # Dark trailing primary wing feathers
        w_back = cubic_bezier(
            (cx - 280 * sc, cy - 170 * sc),
            (cx - 110 * sc, cy - 230 * sc),
            (cx + 80 * sc, cy - 190 * sc),
            (cx + 250 * sc, cy - 125 * sc),
        )
        draw_variable_ribbon(d, w_back, 16 * sc, 54 * sc, 18 * sc, (38, 42, 52), (46, 52, 64))
        # White soaring wings
        w_left = cubic_bezier(
            (cx - 265 * sc, cy - 145 * sc),
            (cx - 140 * sc, cy - 165 * sc),
            (cx - 40 * sc, cy - 45 * sc),
            (cx + 15 * sc, cy + 25 * sc),
        )
        w_right = cubic_bezier(
            (cx - 15 * sc, cy + 20 * sc),
            (cx + 75 * sc, cy - 95 * sc),
            (cx + 155 * sc, cy - 145 * sc),
            (cx + 240 * sc, cy - 102 * sc),
        )
        draw_variable_ribbon(d, w_left, 16 * sc, 48 * sc, 36 * sc, (252, 250, 246), (242, 242, 238), outline=(44, 48, 58, 220))
        draw_variable_ribbon(d, w_right, 34 * sc, 44 * sc, 14 * sc, (252, 250, 246), (244, 244, 240), outline=(44, 48, 58, 220))
        # Graceful outstretched neck, vermilion crown, gold beak, trailing legs
        neck = cubic_bezier(
            (cx + 10 * sc, cy + 20 * sc),
            (cx + 95 * sc, cy - 25 * sc),
            (cx + 165 * sc, cy + 12 * sc),
            (cx + 235 * sc, cy + 26 * sc),
        )
        draw_variable_ribbon(d, neck, 26 * sc, 10 * sc, 16 * sc, (252, 250, 246), (252, 250, 246), outline=(44, 48, 58, 200))
        # Vermilion crown dot
        hx, hy = cx + 226 * sc, cy + 18 * sc
        d.ellipse((hx - 20 * sc, hy - 18 * sc, hx + 20 * sc, hy + 18 * sc), fill=(218, 66, 54, 255))
        # Beak
        d.polygon([(hx + 18 * sc, hy - 6 * sc), (hx + 76 * sc, hy + 8 * sc), (hx + 16 * sc, hy + 14 * sc)], fill=(224, 168, 62, 255))
        # Trailing legs
        d.line([(cx - 35 * sc, cy + 32 * sc), (cx - 195 * sc, cy + 92 * sc)], fill=(46, 50, 58, 255), width=max(4, int(9 * sc)))
        d.line([(cx - 25 * sc, cy + 44 * sc), (cx - 180 * sc, cy + 114 * sc)], fill=(46, 50, 58, 255), width=max(4, int(8 * sc)))

    draw_crane(1010, 445, 1.05)
    draw_crane(1570, 355, 0.72)
    draw_crane(560, 640, 0.68)

    add_spray_splatter(d, rng, [(252, 248, 236), (232, 92, 74), (244, 198, 92)], 120)
    img = draw_graffiti_hangul(
        img,
        "안동",
        (1640, 740),
        220,
        (228, 86, 68),
        (194, 58, 48),
        (252, 248, 238),
        shadow=(42, 46, 58),
        angle=3,
        stroke_w=14,
        extrude=14,
        drips=False,
        seed=4,
    )
    return img


def paint_05_korean_red_pine(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (238, 230, 206), (206, 224, 192), vertical=False)
    d = ImageDraw.Draw(img)
    # Bold vermilion sun disc behind pine boughs
    d.ellipse((1060, 120, 1620, 680), fill=(224, 98, 72, 225))
    d.ellipse((1105, 165, 1575, 635), fill=(236, 132, 86, 140))

    # Sweeping gnarled cinnamon-red Korean pine trunk & limbs
    trunk = cubic_bezier((320, 990), (420, 640), (740, 370), (1640, 290))
    draw_variable_ribbon(d, trunk, 125, 36, 34, (132, 64, 44), (186, 102, 64), outline=(52, 32, 24, 255))
    b1 = cubic_bezier((580, 560), (420, 420), (260, 370), (140, 330))
    draw_variable_ribbon(d, b1, 66, 14, 24, (148, 74, 48), (174, 94, 58), outline=(52, 32, 24, 255))
    b2 = cubic_bezier((940, 405), (1140, 485), (1290, 520), (1460, 540))
    draw_variable_ribbon(d, b2, 58, 12, 22, (152, 78, 52), (178, 98, 62), outline=(52, 32, 24, 255))

    # Sculptural layered May emerald/olive pine needle pads
    pads = [
        (240, 310, 240, 105),
        (820, 215, 330, 125),
        (1520, 245, 310, 118),
        (1340, 525, 290, 110),
        (560, 290, 220, 92),
    ]
    for px, py, rx, ry in pads:
        d.ellipse((px - rx, py - ry + 26, px + rx, py + ry + 26), fill=(42, 78, 46, 255), outline=(28, 52, 32, 255), width=8)
        d.ellipse((px - rx * 0.9, py - ry * 0.85, px + rx * 0.9, py + ry * 0.85), fill=(72, 126, 62, 255))
        d.ellipse((px - rx * 0.65, py - ry * 0.72, px + rx * 0.55, py + ry * 0.35), fill=(108, 162, 78, 230))
        # Pine needle starburst strokes
        for k in range(14):
            ang = math.pi + (k / 13.0) * math.pi
            x1 = px + math.cos(ang) * rx * 0.72
            y1 = py + math.sin(ang) * ry * 0.72
            d.line([(x1, y1), (x1 + math.cos(ang) * 28, y1 + math.sin(ang) * 28)], fill=(44, 88, 46, 255), width=6)

    add_spray_splatter(d, rng, [(72, 126, 62), (186, 102, 64), (224, 98, 72)], 130)
    img = draw_graffiti_hangul(
        img,
        "안동",
        (1260, 780),
        250,
        (68, 118, 62),
        (36, 68, 42),
        (248, 242, 216),
        shadow=(32, 46, 34),
        angle=-2,
        stroke_w=16,
        extrude=16,
        drips=True,
        seed=5,
    )
    return img


def paint_06_hangul_andong(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (48, 158, 116), (248, 214, 92), (96, 196, 134), vertical=False)
    d = ImageDraw.Draw(img)
    # Chunky overlapping street-art bubble clouds
    for cx, cy, rx, ry, col in (
        (520, 520, 350, 355, (242, 106, 90)),
        (1040, 480, 410, 395, (250, 214, 78)),
        (1550, 520, 340, 350, (62, 188, 166)),
    ):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col + (255,), outline=(26, 30, 40, 255), width=18)
    # Wildstyle dynamic swooshes & arrows
    sw = cubic_bezier((90, 820), (480, 120), (1540, 120), (1950, 780))
    draw_variable_ribbon(d, sw, 26, 38, 24, (254, 248, 230), (254, 248, 230), outline=(26, 30, 40, 255))
    # Arrow heads
    d.polygon([(1975, 815), (1890, 735), (1955, 695)], fill=(254, 248, 230, 255), outline=(26, 30, 40, 255))
    # Star bursts
    for sx, sy, sr, col in ((220, 220, 72, (252, 234, 98)), (1810, 230, 68, (242, 106, 90))):
        pts = []
        for k in range(10):
            a = k * math.pi / 5 - math.pi / 2
            rad = sr if k % 2 == 0 else sr * 0.42
            pts.append((sx + math.cos(a) * rad, sy + math.sin(a) * rad))
        d.polygon(pts, fill=col + (255,), outline=(26, 30, 40, 255))

    add_spray_splatter(d, rng, [(255, 248, 224), (242, 98, 84), (36, 146, 132), (252, 218, 82)], 210)
    img = draw_graffiti_hangul(
        img,
        "안동",
        (1024, 495),
        440,
        (255, 246, 152),
        (246, 178, 64),
        (22, 26, 36),
        shadow=(20, 24, 34),
        angle=-4,
        stroke_w=24,
        extrude=28,
        drips=True,
        seed=6,
    )
    return img


def paint_07_hangul_jeonghadong(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (44, 94, 178), (64, 172, 176), vertical=False)
    d = ImageDraw.Draw(img)
    # Wildstyle diagonal geometric shards in mint & apricot
    d.polygon([(90, 180), (980, 90), (880, 860), (140, 920)], fill=(118, 218, 178, 255), outline=(22, 34, 58, 255))
    d.polygon([(960, 120), (1940, 180), (1890, 910), (1040, 860)], fill=(246, 164, 106, 255), outline=(22, 34, 58, 255))
    # Wildstyle looping spray ribbon
    rib = cubic_bezier((80, 260), (540, 960), (1480, 940), (1960, 220))
    draw_variable_ribbon(d, rib, 22, 34, 22, (254, 236, 136), (252, 186, 98), outline=(22, 34, 58, 255))

    add_spray_splatter(d, rng, [(254, 232, 128), (132, 230, 194), (248, 136, 96), (252, 252, 255)], 200)
    img = draw_graffiti_hangul(
        img,
        "정하동",
        (1024, 490),
        375,
        (252, 254, 255),
        (174, 244, 228),
        (20, 34, 70),
        shadow=(18, 28, 56),
        angle=3,
        stroke_w=22,
        extrude=26,
        drips=True,
        seed=7,
    )
    return img


def paint_08_hangul_gangnam(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (240, 230, 208), (232, 220, 196), vertical=False)
    d = ImageDraw.Draw(img)
    # Terracotta & deep river-teal Bauhaus geometric panels
    d.rounded_rectangle((68, 72, 780, 952), radius=34, fill=(204, 94, 68, 255))
    d.rounded_rectangle((1268, 72, 1980, 952), radius=34, fill=(42, 122, 128, 255))
    # Center ochre sun circle + graphic bars
    d.ellipse((644, 132, 1404, 892), fill=(244, 196, 92, 255), outline=(34, 42, 52, 255), width=18)
    for i in range(4):
        y = 160 + i * 195
        d.rounded_rectangle((130, y, 420, y + 66), radius=24, fill=(246, 238, 218, 255))
        d.rounded_rectangle((1620, y, 1910, y + 66), radius=24, fill=(244, 202, 102, 255))
    # Geometric accent curve
    sw = cubic_bezier((180, 860), (760, 920), (1440, 740), (1860, 170))
    draw_variable_ribbon(d, sw, 18, 22, 18, (34, 42, 52), (34, 42, 52))

    add_spray_splatter(d, rng, [(204, 94, 68), (42, 122, 128), (244, 196, 92)], 150)
    img = draw_graffiti_hangul(
        img,
        "강남",
        (1024, 490),
        420,
        (252, 248, 236),
        (254, 230, 162),
        (30, 36, 46),
        shadow=(28, 34, 44),
        angle=-3,
        stroke_w=22,
        extrude=24,
        drips=True,
        seed=8,
    )
    return img


def paint_09_spring_butterflies(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (186, 230, 172), (142, 206, 168), (230, 242, 184), vertical=False)
    d = ImageDraw.Draw(img)

    # Curving May spring stems
    st1 = cubic_bezier((90, 960), (360, 620), (680, 380), (1240, 180))
    st2 = cubic_bezier((1960, 940), (1680, 660), (1420, 480), (1120, 320))
    draw_variable_ribbon(d, st1, 22, 14, 12, (56, 124, 60), (88, 158, 72))
    draw_variable_ribbon(d, st2, 20, 12, 10, (62, 134, 64), (96, 168, 78))

    # Fresh May green veined leaves
    leaves = [
        (340, 740, 150, 82, -32, (74, 146, 64)),
        (560, 490, 175, 92, 24, (98, 168, 72)),
        (960, 260, 160, 84, -18, (118, 184, 80)),
        (1580, 680, 180, 94, 30, (70, 138, 66)),
        (1740, 460, 145, 76, -24, (106, 174, 76)),
    ]
    for lx, ly, rx, ry, ang, col in leaves:
        lt = Image.new("RGBA", (rx * 3, ry * 3), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lt)
        cx, cy = lt.width // 2, lt.height // 2
        ld.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col + (255,), outline=(42, 88, 44, 255), width=9)
        ld.line([(cx - rx + 18, cy), (cx + rx - 18, cy)], fill=(182, 228, 136, 220), width=6)
        lt = lt.rotate(ang, resample=Image.Resampling.BICUBIC, expand=True)
        img.alpha_composite(lt, (lx - lt.width // 2, ly - lt.height // 2))

    # Korean Swallowtail Butterflies (호랑나비)
    def draw_butterfly(bx: int, by: int, sc: float, rot: float) -> None:
        sz = int(560 * sc)
        bt = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        bd = ImageDraw.Draw(bt)
        cx, cy = sz // 2, sz // 2
        dark = (34, 38, 44, 255)
        yel = (250, 214, 74, 255)
        amber = (242, 184, 62, 255)
        for sign in (-1, 1):
            # Upper wing
            bd.polygon(
                [
                    (cx, cy - 20 * sc),
                    (cx + sign * 215 * sc, cy - 175 * sc),
                    (cx + sign * 235 * sc, cy - 35 * sc),
                    (cx + sign * 120 * sc, cy + 35 * sc),
                ],
                fill=yel,
                outline=dark,
            )
            bd.line([(cx, cy - 15 * sc), (cx + sign * 200 * sc, cy - 140 * sc)], fill=dark, width=max(5, int(11 * sc)))
            bd.line([(cx, cy), (cx + sign * 215 * sc, cy - 45 * sc)], fill=dark, width=max(4, int(9 * sc)))
            # Lower swallowtail wing
            bd.polygon(
                [
                    (cx, cy + 12 * sc),
                    (cx + sign * 145 * sc, cy + 32 * sc),
                    (cx + sign * 120 * sc, cy + 168 * sc),
                    (cx + sign * 65 * sc, cy + 215 * sc),
                    (cx + sign * 25 * sc, cy + 135 * sc),
                ],
                fill=amber,
                outline=dark,
            )
            # Wing jewel spots (coral & river teal)
            bd.ellipse((cx + sign * 95 * sc - 18 * sc, cy + 88 * sc - 18 * sc, cx + sign * 95 * sc + 18 * sc, cy + 88 * sc + 18 * sc), fill=(62, 168, 178, 255))
            bd.ellipse((cx + sign * 65 * sc - 14 * sc, cy + 132 * sc - 14 * sc, cx + sign * 65 * sc + 14 * sc, cy + 132 * sc + 14 * sc), fill=(236, 102, 82, 255))
        # Thorax & antennae
        bd.rounded_rectangle((cx - 18 * sc, cy - 90 * sc, cx + 18 * sc, cy + 120 * sc), radius=14, fill=dark)
        bd.arc((cx - 75 * sc, cy - 170 * sc, cx, cy - 70 * sc), 180, 340, fill=dark, width=max(3, int(6 * sc)))
        bd.arc((cx, cy - 170 * sc, cx + 75 * sc, cy - 70 * sc), 200, 360, fill=dark, width=max(3, int(6 * sc)))
        bt = bt.rotate(rot, resample=Image.Resampling.BICUBIC, expand=True)
        img.alpha_composite(bt, (bx - bt.width // 2, by - bt.height // 2))

    draw_butterfly(920, 560, 1.05, 16)
    draw_butterfly(1450, 320, 0.78, -18)
    d = ImageDraw.Draw(img)
    add_spray_splatter(d, rng, [(252, 232, 114), (244, 148, 108), (78, 168, 128), (255, 252, 236)], 160)
    img = draw_graffiti_hangul(
        img,
        "정하",
        (360, 260),
        205,
        (252, 246, 206),
        (164, 224, 124),
        (42, 84, 48),
        angle=-5,
        stroke_w=13,
        extrude=14,
        drips=False,
        seed=9,
    )
    return img


def paint_10_dosan_rooflines(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (226, 216, 194), (166, 202, 194), vertical=True)
    d = ImageDraw.Draw(img)
    # Ochre rising sun
    d.ellipse((1360, 90, 1740, 470), fill=(218, 166, 78, 255))
    # Warm timber columns
    for px in (280, 680, 1240, 1680):
        d.rectangle((px - 22, 420, px + 22, 980), fill=(124, 80, 52, 225))

    # Three sweeping upturned Andong hanok giwa rooflines
    roofs = [
        (340, 84, (64, 76, 92), (122, 164, 152)),
        (585, 92, (50, 62, 76), (206, 154, 78)),
        (820, 74, (74, 90, 104), (98, 148, 138)),
    ]
    for ry, dip, col, trim in roofs:
        pts = cubic_bezier((60, ry - 95), (560, ry + dip), (1488, ry + dip), (1988, ry - 95), steps=64)
        draw_variable_ribbon(d, pts, 54, 32, 54, col, col, outline=(32, 38, 48, 255))
        # Scalloped giwa roof tile end-caps along lower eave
        for i in range(2, len(pts) - 2, 3):
            x, y = pts[i]
            d.ellipse((x - 20, y + 18, x + 20, y + 54), fill=trim + (255,), outline=(36, 44, 54, 255), width=4)
        trim_pts = [(x, y + 36) for x, y in pts]
        draw_variable_ribbon(d, trim_pts, 12, 8, 12, trim, trim)

    add_spray_splatter(d, rng, [(218, 166, 78), (122, 164, 152), (64, 76, 92)], 110)
    # Red seal stamp + "안동"
    d.rounded_rectangle((140, 110, 650, 355), radius=26, fill=(198, 72, 58, 235), outline=(248, 240, 214, 255), width=10)
    img = draw_graffiti_hangul(
        img,
        "안동",
        (395, 230),
        195,
        (252, 246, 224),
        (244, 224, 178),
        (46, 54, 68),
        angle=0,
        stroke_w=12,
        extrude=10,
        drips=False,
        seed=10,
    )
    return img


def paint_11_folk_festival_ribbons(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (248, 240, 220), (236, 222, 196), vertical=False)
    d = ImageDraw.Draw(img)
    # Korean festival buk drum medallion (cheerful spring palette)
    cx, cy = 670, 512
    d.ellipse((cx - 335, cy - 335, cx + 335, cy + 335), fill=(226, 86, 68, 255), outline=(42, 32, 32, 255), width=18)
    d.ellipse((cx - 230, cy - 230, cx + 230, cy + 230), fill=(246, 202, 76, 255), outline=(42, 32, 32, 255), width=12)
    d.ellipse((cx - 125, cy - 125, cx + 125, cy + 125), fill=(46, 138, 168, 255))
    # Drum rim studs
    for k in range(16):
        a = k * math.pi / 8
        sx = cx + math.cos(a) * 282
        sy = cy + math.sin(a) * 282
        d.ellipse((sx - 16, sy - 16, sx + 16, sy + 16), fill=(252, 244, 220, 255), outline=(42, 32, 32, 255), width=4)

    # Swirling sangmo festival ribbons (5 vibrant spring colors)
    ribbons = [
        ((80, 260), (540, 40), (1280, 920), (1960, 260), (228, 78, 64), (248, 148, 78), 54),
        ((80, 560), (620, 920), (1340, 120), (1960, 520), (42, 152, 168), (98, 208, 178), 48),
        ((80, 820), (680, 320), (1380, 780), (1960, 780), (244, 196, 68), (122, 186, 86), 44),
        ((140, 160), (880, 760), (1460, 180), (1920, 880), (74, 158, 96), (46, 128, 172), 36),
    ]
    for p0, p1, p2, p3, c0, c1, w in ribbons:
        pts = cubic_bezier(p0, p1, p2, p3, steps=64)
        draw_variable_ribbon(d, pts, w, w * 0.4, w * 0.7, c0, c1, outline=(36, 30, 34, 220))

    add_spray_splatter(d, rng, [(226, 78, 64), (246, 202, 76), (46, 152, 168), (84, 172, 96)], 190)
    img = draw_graffiti_hangul(
        img,
        "하회",
        (1470, 490),
        290,
        (236, 84, 68),
        (246, 156, 72),
        (252, 248, 232),
        shadow=(42, 32, 34),
        angle=5,
        stroke_w=18,
        extrude=18,
        drips=True,
        seed=11,
    )
    return img


def paint_12_sun_river_valley(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (164, 214, 224), (246, 204, 152), (232, 234, 198), vertical=True)
    d = ImageDraw.Draw(img)
    cx, cy = 1024, 410
    # Crisp geometric radial sun rays
    for k in range(12):
        a0 = math.radians(-170 + k * 15)
        a1 = a0 + math.radians(7.5)
        d.polygon(
            [
                (cx, cy),
                (cx + math.cos(a0) * 1200, cy + math.sin(a0) * 1200),
                (cx + math.cos(a1) * 1200, cy + math.sin(a1) * 1200),
            ],
            fill=(252, 234, 152, 95),
        )
    # Warm coral-gold sun disc
    d.ellipse((cx - 245, cy - 245, cx + 245, cy + 245), fill=(244, 156, 78, 255))
    d.ellipse((cx - 175, cy - 175, cx + 175, cy + 175), fill=(252, 204, 98, 210))

    # Terraced pastel spring hills
    h1 = cubic_bezier((32, 620), (540, 450), (1260, 740), (2016, 560)) + [(2016, 992), (32, 992)]
    h2 = cubic_bezier((32, 740), (620, 860), (1320, 560), (2016, 760)) + [(2016, 992), (32, 992)]
    d.polygon(h1, fill=(134, 188, 102, 255))
    d.polygon(h2, fill=(84, 152, 86, 255))
    # Valley turquoise river ribbon
    riv = cubic_bezier((32, 895), (620, 795), (1380, 965), (2016, 865))
    draw_variable_ribbon(d, riv, 72, 34, 72, (46, 158, 178), (94, 208, 198), outline=(244, 248, 244, 220))

    add_spray_splatter(d, rng, [(252, 234, 152), (242, 138, 86), (94, 208, 198)], 110)
    img = draw_graffiti_hangul(
        img,
        "안동강남",
        (1024, 250),
        220,
        (254, 250, 236),
        (246, 232, 188),
        (48, 84, 72),
        angle=0,
        stroke_w=15,
        extrude=14,
        drips=False,
        seed=12,
    )
    return img


def paint_13_school_collage(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (242, 246, 234), (250, 236, 186), (204, 236, 244), vertical=False)
    d = ImageDraw.Draw(img)

    # Playful pastel splatter clouds
    for cx, cy, r, col in (
        (360, 520, 230, (252, 214, 96, 130)),
        (1024, 520, 290, (132, 212, 238, 130)),
        (1660, 520, 230, (144, 216, 158, 130)),
    ):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=col)

    # Oversized colored pencil (left, angled)
    def draw_pencil(px: int, py: int, body_col: tuple[int, int, int], ang: float) -> None:
        pt = Image.new("RGBA", (620, 180), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pt)
        ink = (46, 52, 62, 255)
        pd.rounded_rectangle((40, 46, 128, 134), radius=24, fill=(238, 132, 132, 255), outline=ink, width=8)
        pd.rectangle((112, 46, 152, 134), fill=(212, 216, 222, 255), outline=ink, width=8)
        pd.rectangle((152, 46, 465, 134), fill=body_col + (255,), outline=ink, width=8)
        pd.polygon([(465, 46), (576, 90), (465, 134)], fill=(238, 206, 162, 255), outline=ink)
        pd.polygon([(534, 73), (576, 90), (534, 107)], fill=ink)
        pt = pt.rotate(ang, resample=Image.Resampling.BICUBIC, expand=True)
        img.alpha_composite(pt, (px - pt.width // 2, py - pt.height // 2))

    draw_pencil(360, 620, (248, 198, 68), 32)
    draw_pencil(1680, 660, (92, 188, 132), -24)

    # Origami paper plane & dashed curved trail
    trail = cubic_bezier((160, 320), (620, 70), (1120, 340), (1560, 200), steps=36)
    for i in range(0, len(trail) - 1, 2):
        d.line([trail[i], trail[i + 1]], fill=(68, 148, 204, 255), width=12)
    # Paper airplane body
    d.polygon([(1560, 200), (1795, 118), (1685, 295)], fill=(252, 252, 255, 255), outline=(54, 118, 174, 255))
    d.polygon([(1560, 200), (1795, 118), (1645, 232)], fill=(214, 236, 248, 255), outline=(54, 118, 174, 255))

    # Cheerful musical eighth notes
    for nx, ny, col in ((520, 245, (236, 106, 84)), (1410, 740, (74, 152, 212))):
        d.ellipse((nx - 42, ny - 28, nx + 42, ny + 28), fill=col + (255,))
        d.rectangle((nx + 28, ny - 145, nx + 44, ny), fill=col + (255,))
        d.polygon([(nx + 44, ny - 145), (nx + 115, ny - 115), (nx + 115, ny - 82), (nx + 44, ny - 112)], fill=col + (255,))

    # Cheerful 5-point stars
    for sx, sy, sr, col in ((250, 210, 52, (248, 198, 68)), (1815, 320, 56, (236, 106, 84)), (990, 840, 48, (92, 188, 132))):
        pts = []
        for k in range(10):
            a = k * math.pi / 5 - math.pi / 2
            rad = sr if k % 2 == 0 else sr * 0.44
            pts.append((sx + math.cos(a) * rad, sy + math.sin(a) * rad))
        d.polygon(pts, fill=col + (255,), outline=(48, 54, 66, 255))

    add_spray_splatter(d, rng, [(248, 198, 68), (236, 106, 84), (92, 188, 132), (74, 152, 212)], 150)
    img = draw_graffiti_hangul(
        img,
        "정하동",
        (1024, 520),
        295,
        (78, 168, 224),
        (86, 188, 138),
        (255, 252, 238),
        shadow=(42, 74, 104),
        angle=-3,
        stroke_w=18,
        extrude=18,
        drips=True,
        seed=13,
    )
    return img


def paint_14_river_koi_lotus(img: Image.Image, rng: random.Random) -> Image.Image:
    img = paste_panel_backdrop(img, (26, 102, 118), (24, 88, 108), (44, 142, 144), vertical=False)
    d = ImageDraw.Draw(img)

    # Water ripples
    for cx, cy, r in ((1024, 512, 340), (1024, 512, 435), (420, 290, 210), (1660, 740, 230)):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(146, 224, 218, 105), width=8)

    # Notched emerald lotus pads
    pads = [
        (330, 260, 210, 35, (56, 148, 92)),
        (1710, 745, 225, 210, (66, 164, 102)),
        (1690, 240, 148, 130, (82, 178, 112)),
        (350, 780, 162, 315, (50, 136, 86)),
    ]
    for lx, ly, r, notch_deg, col in pads:
        d.pieslice(
            (lx - r, ly - r, lx + r, ly + r),
            start=notch_deg + 16,
            end=notch_deg + 344,
            fill=col + (255,),
            outline=(168, 232, 188, 255),
            width=8,
        )
        # Radial pad veins
        for k in range(7):
            a = math.radians(notch_deg + 45 + k * 44)
            d.line([(lx, ly), (lx + math.cos(a) * r * 0.85, ly + math.sin(a) * r * 0.85)], fill=(142, 214, 164, 145), width=4)

    # Coral lotus blossom on upper-left pad
    fx, fy = 365, 240
    for k in range(8):
        a = k * math.pi / 4
        px, py = fx + math.cos(a) * 58, fy + math.sin(a) * 58
        d.ellipse((px - 42, py - 42, px + 42, py + 42), fill=(246, 164, 148, 255), outline=(252, 242, 218, 255), width=5)
    d.ellipse((fx - 38, fy - 38, fx + 38, fy + 38), fill=(252, 214, 106, 255))

    # Twin sinuous koi fish circling center
    koi1 = cubic_bezier((560, 650), (740, 260), (1180, 240), (1380, 440), steps=56)
    draw_variable_ribbon(d, koi1, 18, 118, 64, (238, 98, 62), (252, 198, 86), outline=(24, 62, 72, 220))
    # Koi 1 flowing tail fan & spots
    d.polygon([(560, 650), (430, 720), (485, 620), (435, 550)], fill=(250, 186, 118, 225))
    d.ellipse((1340, 412, 1364, 436), fill=(24, 34, 42, 255))

    koi2 = cubic_bezier((1490, 385), (1320, 770), (880, 785), (675, 595), steps=56)
    draw_variable_ribbon(d, koi2, 18, 112, 60, (248, 198, 82), (252, 244, 212), outline=(24, 62, 72, 220))
    d.polygon([(1490, 385), (1620, 315), (1565, 415), (1615, 485)], fill=(252, 232, 158, 225))
    d.ellipse((690, 580, 714, 604), fill=(24, 34, 42, 255))

    add_spray_splatter(d, rng, [(248, 198, 82), (238, 108, 68), (168, 232, 218)], 150)
    img = draw_graffiti_hangul(
        img,
        "낙동",
        (1024, 512),
        210,
        (254, 248, 224),
        (238, 214, 152),
        (20, 64, 76),
        angle=0,
        stroke_w=14,
        extrude=14,
        drips=False,
        seed=14,
    )
    return img


THEMES: list[tuple[int, str, str, str, str, Callable[[Image.Image, random.Random], Image.Image]]] = [
    (1, "01_hahoe_mask", "Hahoe Mask Pop Art", "하회탈", "하회", paint_01_hahoe_mask),
    (2, "02_nakdong_river", "Nakdong River Waves", "낙동강 물결", "낙동", paint_02_nakdong_river),
    (3, "03_woryeonggyo_bridge", "Woryeonggyo Bridge", "월영교", "월영", paint_03_woryeonggyo_bridge),
    (4, "04_flying_cranes", "Flying Cranes", "안동 학", "안동", paint_04_flying_cranes),
    (5, "05_korean_red_pine", "Korean Red Pine", "안동 적송", "안동", paint_05_korean_red_pine),
    (6, "06_hangul_andong", "Hangul Throw-Up Andong", "안동 스로우업", "안동", paint_06_hangul_andong),
    (7, "07_hangul_jeonghadong", "Hangul Throw-Up Jeongha-dong", "정하동 와일드스타일", "정하동", paint_07_hangul_jeonghadong),
    (8, "08_hangul_gangnam", "Hangul Street Mural Gangnam", "강남 지오메트릭", "강남", paint_08_hangul_gangnam),
    (9, "09_spring_butterflies", "May Spring Butterflies & Leaves", "5월 봄나비", "정하", paint_09_spring_butterflies),
    (10, "10_dosan_rooflines", "Dosan Seowon Rooflines", "안동 기와지붕", "안동", paint_10_dosan_rooflines),
    (11, "11_folk_festival_ribbons", "Folk Festival Drums & Ribbons", "안동 탈춤 상모", "하회", paint_11_folk_festival_ribbons),
    (12, "12_sun_river_valley", "Andong Sun & River Valley", "안동 강변 언덕", "안동강남", paint_12_sun_river_valley),
    (13, "13_school_collage", "Jeongha-dong School Stencil Collage", "정하동 꿈나무 벽화", "정하동", paint_13_school_collage),
    (14, "14_river_koi_lotus", "Nakdong Koi & Lotus Leaves", "낙동강 잉어와 연잎", "낙동", paint_14_river_koi_lotus),
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> None:
    PNG_DIR.mkdir(parents=True, exist_ok=True)
    records = []
    for idx, theme_id, name, kr_title, tag_word, painter in THEMES:
        rng = random.Random(20260501 + idx * 1013)
        base, grain = make_concrete_substrate(idx)
        art = painter(base, rng)
        final_hi = apply_weathering_and_concrete_texture(art, grain, idx)
        final_out = final_hi.resize((OUT_W, OUT_H), Image.Resampling.LANCZOS).convert("RGB")

        out_path = PNG_DIR / f"{theme_id}.png"
        final_out.save(out_path, format="PNG", optimize=True)
        digest = sha256_file(out_path)
        rel_path = out_path.relative_to(REPO_ROOT).as_posix()
        records.append(
            {
                "index": idx,
                "id": theme_id,
                "name": name,
                "korean_title": kr_title,
                "tag_word": tag_word,
                "file": rel_path,
                "width": OUT_W,
                "height": OUT_H,
                "bytes": out_path.stat().st_size,
                "sha256": digest,
                "uploaded_asset_id": None,
            }
        )
        print(f"[{idx:02d}/14] {rel_path} ({out_path.stat().st_size:,} B) sha256={digest[:16]}...")

    manifest = {
        "order": "owner_barrier_graffiti",
        "season": "2026-05-w1",
        "season_label": "first week of May, clear weather",
        "generator": "assets/blender/nature/graffiti/generate_graffiti_pngs.py",
        "resolution": f"{OUT_W}x{OUT_H}",
        "count": len(records),
        "upload_ready": True,
        "murals": records,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Manifest written: {MANIFEST_PATH} ({len(records)} murals)")


if __name__ == "__main__":
    main()
