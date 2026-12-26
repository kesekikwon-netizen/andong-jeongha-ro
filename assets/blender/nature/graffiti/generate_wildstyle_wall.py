#!/usr/bin/env python3
"""
Procedural Urban Wildstyle Graffiti Wall Generator
North wall behind Gangnam 1-gil (x = 55..155, 100m x 82m)

Generates:
  - assets/blender/nature/graffiti/strips/north_gangnam1_100m.png          (2048 x 1024)
  - assets/blender/nature/graffiti/strips/north_gangnam1_L.png             (1024 x 512)
  - assets/blender/nature/graffiti/strips/north_gangnam1_R.png             (1024 x 512)
  - assets/blender/nature/graffiti/strips/north_gangnam1_street_crop.png   (2048 x 180, 0..14.4m)
  - assets/blender/nature/graffiti/strips/north_gangnam1_decoded_preview.png (1024 x 256, 90-color RLE round-trip)
  - src/shared/Nature/GraffitiStripData.luau                               (--!strict, 512 x 256 x 2 tiles)

100% original, family-friendly Korean/Andong street art.
NO printed system fonts — every letter is hand-built from procedural wildstyle/bubble strokes.
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# ---------------------------------------------------------------------------
# Paths & Constants
# ---------------------------------------------------------------------------
SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[3]  # assets/blender/nature/graffiti -> repo root
STRIPS_DIR = SCRIPT_DIR / "strips"
LUAU_OUT = REPO_ROOT / "src" / "shared" / "Nature" / "GraffitiStripData.luau"

W, H = 2048, 1024  # 100m wide x 82m tall
TILE_W, TILE_H = 512, 256
NUM_COLORS = 90
CHUNK_LEN = 4000

ALPHA = "".join(chr(c) for c in list(range(35, 92)) + list(range(93, 126)))
assert len(ALPHA) == 90
assert '"' not in ALPHA and "\\" not in ALPHA


# ---------------------------------------------------------------------------
# Fast NumPy Noise & Compositing Utilities
# ---------------------------------------------------------------------------
def value_noise(h: int, w: int, grid_h: int, grid_w: int, rng: np.random.Generator) -> np.ndarray:
    small = rng.random((grid_h, grid_w), dtype=np.float32)
    img = Image.fromarray((small * 255.0).astype(np.uint8), mode="L")
    up = img.resize((w, h), Image.Resampling.BICUBIC)
    return np.asarray(up, dtype=np.float32) / 255.0


def fbm_noise(
    h: int,
    w: int,
    octaves: list[tuple[int, int, float]],
    rng: np.random.Generator,
) -> np.ndarray:
    acc = np.zeros((h, w), dtype=np.float32)
    wsum = 0.0
    for gh, gw, weight in octaves:
        acc += value_noise(h, w, gh, gw, rng) * weight
        wsum += weight
    return acc / max(wsum, 1e-6)


def alpha_composite_rgb(
    base: np.ndarray,
    fg_rgb: np.ndarray,
    alpha: np.ndarray,
    x0: int = 0,
    y0: int = 0,
) -> None:
    bh, bw, _ = base.shape
    fh, fw = alpha.shape
    sx0 = max(0, -x0)
    sy0 = max(0, -y0)
    dx0 = max(0, x0)
    dy0 = max(0, y0)
    cw = min(fw - sx0, bw - dx0)
    ch = min(fh - sy0, bh - dy0)
    if cw <= 0 or ch <= 0:
        return
    a = alpha[sy0 : sy0 + ch, sx0 : sx0 + cw, None]
    dst = base[dy0 : dy0 + ch, dx0 : dx0 + cw]
    src = fg_rgb[sy0 : sy0 + ch, sx0 : sx0 + cw]
    base[dy0 : dy0 + ch, dx0 : dx0 + cw] = dst * (1.0 - a) + src * a


def alpha_composite_color(
    base: np.ndarray,
    color: tuple[int, int, int],
    alpha: np.ndarray,
    x0: int = 0,
    y0: int = 0,
) -> None:
    bh, bw, _ = base.shape
    fh, fw = alpha.shape
    sx0 = max(0, -x0)
    sy0 = max(0, -y0)
    dx0 = max(0, x0)
    dy0 = max(0, y0)
    cw = min(fw - sx0, bw - dx0)
    ch = min(fh - sy0, bh - dy0)
    if cw <= 0 or ch <= 0:
        return
    a = alpha[sy0 : sy0 + ch, sx0 : sx0 + cw, None]
    col = np.array(color, dtype=np.float32)[None, None, :]
    dst = base[dy0 : dy0 + ch, dx0 : dx0 + cw]
    base[dy0 : dy0 + ch, dx0 : dx0 + cw] = dst * (1.0 - a) + col * a


def paste_rgba_pil(base: np.ndarray, overlay: Image.Image, x0: int = 0, y0: int = 0) -> None:
    arr = np.asarray(overlay, dtype=np.float32)
    alpha_composite_rgb(base, arr[:, :, :3], arr[:, :, 3] / 255.0, x0, y0)


def dilate_mask(mask_u8: np.ndarray, radius: int) -> np.ndarray:
    if radius <= 0:
        return mask_u8
    img = Image.fromarray(mask_u8, mode="L")
    if radius <= 6:
        b = img.filter(ImageFilter.GaussianBlur(radius=radius * 0.72))
        arr = np.asarray(b, dtype=np.float32)
        return np.clip((arr - 18.0) * 14.0, 0.0, 255.0).astype(np.uint8)
    scale = 2 if radius >= 14 else 1
    if scale > 1:
        sw, sh = max(4, img.width // scale), max(4, img.height // scale)
        small = img.resize((sw, sh), Image.Resampling.BILINEAR)
        b = small.filter(ImageFilter.GaussianBlur(radius=(radius / scale) * 0.78))
        up = b.resize((img.width, img.height), Image.Resampling.BILINEAR)
    else:
        up = img.filter(ImageFilter.GaussianBlur(radius=radius * 0.76))
    arr = np.asarray(up, dtype=np.float32)
    return np.clip((arr - 14.0) * 10.0, 0.0, 255.0).astype(np.uint8)


def erode_mask(mask_u8: np.ndarray, radius: int) -> np.ndarray:
    if radius <= 0:
        return mask_u8
    inv = (255 - mask_u8).astype(np.uint8)
    dil = dilate_mask(inv, radius)
    return (255 - dil).astype(np.uint8)


def blur_mask(mask_u8: np.ndarray, radius: float) -> np.ndarray:
    img = Image.fromarray(mask_u8, mode="L")
    b = img.filter(ImageFilter.GaussianBlur(radius=radius))
    return np.asarray(b, dtype=np.float32) / 255.0


# ---------------------------------------------------------------------------
# Spray Paint, Airbrush, Splatter, Roller & Drip Primitives
# ---------------------------------------------------------------------------
def sample_catmull_rom(pts: list[tuple[float, float]], samples_per_seg: int = 16) -> list[tuple[float, float]]:
    if len(pts) <= 1:
        return list(pts)
    if len(pts) == 2:
        (x0, y0), (x1, y1) = pts
        return [
            (x0 + (x1 - x0) * (i / samples_per_seg), y0 + (y1 - y0) * (i / samples_per_seg))
            for i in range(samples_per_seg + 1)
        ]
    ext = [pts[0]] + list(pts) + [pts[-1]]
    out: list[tuple[float, float]] = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for j in range(samples_per_seg):
            t = j / samples_per_seg
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3
            )
            out.append((x, y))
    out.append(pts[-1])
    return out


def sample_closed_catmull_rom(pts: list[tuple[float, float]], samples_per_seg: int = 10) -> list[tuple[float, float]]:
    n = len(pts)
    if n < 3:
        return list(pts)
    out: list[tuple[float, float]] = []
    for i in range(n):
        p0 = pts[(i - 1) % n]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n]
        for j in range(samples_per_seg):
            t = j / samples_per_seg
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3
            )
            out.append((x, y))
    return out


def draw_spray_cloud(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    color: tuple[int, int, int],
    alpha: float,
    rng: np.random.Generator,
    angle_deg: float = 0.0,
    speckle: float = 0.35,
) -> None:
    pad = int(max(rx, ry) * 2.1) + 4
    x0 = max(0, int(cx) - pad)
    y0 = max(0, int(cy) - pad)
    x1 = min(canvas.shape[1], int(cx) + pad)
    y1 = min(canvas.shape[0], int(cy) + pad)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    dx = xx - cx
    dy = yy - cy
    ang = math.radians(angle_deg)
    ca, sa = math.cos(ang), math.sin(ang)
    ux = (dx * ca + dy * sa) / max(rx, 1.0)
    uy = (-dx * sa + dy * ca) / max(ry, 1.0)
    r2 = ux * ux + uy * uy
    falloff = np.exp(-1.7 * r2)
    gh = max(4, (y1 - y0) // 24)
    gw = max(4, (x1 - x0) // 24)
    cloud = value_noise(y1 - y0, x1 - x0, gh, gw, rng)
    grain = rng.random((y1 - y0, x1 - x0), dtype=np.float32)
    mist = falloff * (0.62 + 0.55 * cloud) * ((1.0 - speckle) + speckle * (grain > 0.32))
    a = np.clip(mist * alpha, 0.0, 1.0)
    alpha_composite_color(canvas, color, a, x0, y0)


def draw_spray_splatter(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    radius: float,
    color: tuple[int, int, int],
    count: int,
    rng: np.random.Generator,
    alpha: float = 0.85,
) -> None:
    pad = int(radius * 1.45) + 12
    x0 = max(0, int(cx) - pad)
    y0 = max(0, int(cy) - pad)
    x1 = min(canvas.shape[1], int(cx) + pad)
    y1 = min(canvas.shape[0], int(cy) + pad)
    if x1 <= x0 or y1 <= y0:
        return
    overlay = Image.new("L", (x1 - x0, y1 - y0), 0)
    dr = ImageDraw.Draw(overlay)
    for _ in range(count):
        ang = rng.uniform(0.0, math.tau)
        dist = abs(rng.normal(0.0, radius * 0.48))
        px = cx + math.cos(ang) * dist - x0
        py = cy + math.sin(ang) * dist - y0
        r = rng.choice([1.0, 1.4, 2.0, 2.8, 4.0], p=[0.42, 0.28, 0.16, 0.10, 0.04])
        val = int(rng.uniform(140, 255) * alpha)
        dr.ellipse((px - r, py - r, px + r, py + r), fill=val)
    arr = np.asarray(overlay, dtype=np.float32) / 255.0
    alpha_composite_color(canvas, color, arr, x0, y0)


def draw_paint_drip(
    canvas: np.ndarray,
    x: float,
    y: float,
    length: float,
    width: float,
    color: tuple[int, int, int],
    rng: np.random.Generator,
    alpha: float = 0.88,
) -> None:
    if length < 6:
        return
    x0 = max(0, int(x - width * 2.5) - 4)
    y0 = max(0, int(y) - 4)
    x1 = min(canvas.shape[1], int(x + width * 2.5) + 6)
    y1 = min(canvas.shape[0], int(y + length + width * 2.5) + 6)
    if x1 <= x0 or y1 <= y0:
        return
    overlay = Image.new("L", (x1 - x0, y1 - y0), 0)
    dr = ImageDraw.Draw(overlay)
    steps = max(8, int(length // 3))
    wobble = rng.uniform(-0.8, 0.8)
    for i in range(steps + 1):
        t = i / steps
        px = x - x0 + math.sin(t * 5.0) * wobble * t
        py = y - y0 + t * length
        if t < 0.15:
            r = width * (0.75 - 0.25 * (t / 0.15))
        elif t > 0.86:
            r = width * (0.50 + 0.44 * ((t - 0.86) / 0.14))
        else:
            r = width * (0.50 - 0.10 * math.sin(t * math.pi))
        dr.ellipse((px - r, py - r, px + r, py + r), fill=int(255 * alpha))
    soft = overlay.filter(ImageFilter.GaussianBlur(radius=0.55))
    arr = np.asarray(soft, dtype=np.float32) / 255.0
    alpha_composite_color(canvas, color, arr, x0, y0)


def draw_roller_patch(
    canvas: np.ndarray,
    x: float,
    y: float,
    w: float,
    h: float,
    color: tuple[int, int, int],
    alpha: float,
    rng: np.random.Generator,
    angle_deg: float = 0.0,
) -> None:
    pad = int(max(w, h) * 0.75) + 30
    x0 = max(0, int(x - pad))
    y0 = max(0, int(y - pad))
    x1 = min(canvas.shape[1], int(x + pad))
    y1 = min(canvas.shape[0], int(y + pad))
    if x1 <= x0 or y1 <= y0:
        return
    ph, pw = y1 - y0, x1 - x0
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    ang = math.radians(angle_deg)
    ca, sa = math.cos(ang), math.sin(ang)
    dx = xx - x
    dy = yy - y
    ux = (dx * ca + dy * sa) / max(w * 0.5, 1.0)
    uy = (-dx * sa + dy * ca) / max(h * 0.5, 1.0)

    n1 = fbm_noise(ph, pw, [(5, 5, 0.55), (14, 14, 0.30), (36, 36, 0.15)], rng)
    streaks = value_noise(ph, pw, max(6, ph // 8), max(4, pw // 45), rng)
    dist = np.maximum(np.abs(ux) + (n1 - 0.5) * 0.55, np.abs(uy) + (n1 - 0.5) * 0.50)
    mask = np.clip((1.04 - dist) * 5.2, 0.0, 1.0)
    tex = np.clip(0.55 + 0.55 * streaks + 0.25 * (n1 - 0.5), 0.15, 1.0)
    a = mask * tex * alpha
    alpha_composite_color(canvas, color, a, x0, y0)


def draw_fat_cap_whip(
    canvas: np.ndarray,
    pts: list[tuple[float, float]],
    width_start: float,
    width_end: float,
    color: tuple[int, int, int],
    alpha: float,
    rng: np.random.Generator,
    glow_color: tuple[int, int, int] | None = None,
) -> None:
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    pad = int(max(width_start, width_end) * 2.5) + 24
    x0 = max(0, int(min(xs)) - pad)
    y0 = max(0, int(min(ys)) - pad)
    x1 = min(canvas.shape[1], int(max(xs)) + pad)
    y1 = min(canvas.shape[0], int(max(ys)) + pad)
    if x1 <= x0 or y1 <= y0:
        return
    curve = sample_catmull_rom(pts, samples_per_seg=22)
    mask = Image.new("L", (x1 - x0, y1 - y0), 0)
    dr = ImageDraw.Draw(mask)
    n = len(curve)
    for i, (px, py) in enumerate(curve):
        t = i / max(1, n - 1)
        r = (width_start * (1.0 - t) + width_end * t) * 0.5
        dr.ellipse((px - x0 - r, py - y0 - r, px - x0 + r, py - y0 + r), fill=255)
    if glow_color is not None:
        glow = mask.filter(ImageFilter.GaussianBlur(radius=max(3.0, width_start * 0.6)))
        alpha_composite_color(canvas, glow_color, np.asarray(glow, dtype=np.float32) / 255.0 * (alpha * 0.55), x0, y0)
    soft = mask.filter(ImageFilter.GaussianBlur(radius=1.1))
    alpha_composite_color(canvas, color, np.asarray(soft, dtype=np.float32) / 255.0 * alpha, x0, y0)


def draw_graffiti_star(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    r_outer: float,
    r_inner: float,
    fill_col: tuple[int, int, int],
    outline_col: tuple[int, int, int],
    points: int = 5,
    angle_deg: float = 0.0,
) -> None:
    pad = int(r_outer * 1.6) + 12
    x0 = max(0, int(cx) - pad)
    y0 = max(0, int(cy) - pad)
    x1 = min(canvas.shape[1], int(cx) + pad)
    y1 = min(canvas.shape[0], int(cy) + pad)
    if x1 <= x0 or y1 <= y0:
        return
    im = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    poly = []
    for i in range(points * 2):
        ang = math.radians(angle_deg - 90.0 + i * (180.0 / points))
        rr = r_outer if i % 2 == 0 else r_inner
        poly.append((cx - x0 + math.cos(ang) * rr, cy - y0 + math.sin(ang) * rr))
    dr.polygon(poly, fill=(*fill_col, 245))
    for i in range(len(poly)):
        dr.line([poly[i], poly[(i + 1) % len(poly)]], fill=(*outline_col, 255), width=max(3, int(r_outer * 0.15)))
    dr.ellipse(
        (cx - x0 - r_inner * 0.45, cy - y0 - r_inner * 0.45, cx - x0 + r_inner * 0.45, cy - y0 + r_inner * 0.45),
        fill=(255, 255, 255, 220),
    )
    paste_rgba_pil(canvas, im, x0, y0)


# ---------------------------------------------------------------------------
# Layer 0: Raw Weathered Retaining-Wall Concrete
# ---------------------------------------------------------------------------
def build_concrete_wall(rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray]:
    base_n = fbm_noise(H, W, [(4, 8, 0.45), (12, 24, 0.30), (36, 72, 0.16), (120, 240, 0.09)], rng)
    fine_n = value_noise(H, W, 320, 640, rng)
    micro = rng.normal(0.0, 1.0, (H, W)).astype(np.float32)

    r = 126.0 + (base_n - 0.5) * 44.0 + (fine_n - 0.5) * 18.0 + micro * 4.5
    g = 128.0 + (base_n - 0.5) * 40.0 + (fine_n - 0.5) * 16.0 + micro * 4.0
    b = 122.0 + (base_n - 0.5) * 38.0 + (fine_n - 0.5) * 16.0 + micro * 4.0

    wall = np.stack([r, g, b], axis=-1)

    # Subtle weathered formwork horizontal pour seams (irregular, NOT panel borders!)
    for y_lift in [186, 398, 612, 824]:
        band = np.exp(-0.5 * ((np.arange(H, dtype=np.float32) - y_lift) / 2.2) ** 2)[:, None]
        var = value_noise(H, W, 4, 28, rng)
        wall -= band[:, :, None] * (11.0 + 13.0 * var[:, :, None])

    # Vertical rainwater staining & dark streaks dripping from top coping
    rain_x = fbm_noise(H, W, [(2, 42, 0.50), (5, 110, 0.35), (12, 260, 0.15)], rng)
    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    top_stain = np.exp(-yy * 3.6) * np.clip((rain_x - 0.36) * 2.4, 0.0, 1.0)
    wall[:, :, 0] -= top_stain * 44.0
    wall[:, :, 1] -= top_stain * 40.0
    wall[:, :, 2] -= top_stain * 36.0

    # Bottom dampness & ground splash aging near sidewalk (0..12m)
    bot_damp = np.clip((yy - 0.77) / 0.23, 0.0, 1.0) ** 1.55
    damp_var = fbm_noise(H, W, [(6, 18, 0.6), (18, 54, 0.4)], rng)
    wall[:, :, 0] -= bot_damp * (30.0 + 28.0 * damp_var)
    wall[:, :, 1] -= bot_damp * (24.0 + 22.0 * damp_var)
    wall[:, :, 2] -= bot_damp * (34.0 + 26.0 * damp_var)

    # Subtle concrete tie-rod holes
    im = Image.new("L", (W, H), 0)
    dr = ImageDraw.Draw(im)
    for row_y in [95, 292, 505, 718, 912]:
        for col_x in range(64, W, 148):
            jx = col_x + int(rng.integers(-6, 7))
            jy = row_y + int(rng.integers(-4, 5))
            dr.ellipse((jx - 4, jy - 4, jx + 4, jy + 4), fill=145)
    holes = np.asarray(im.filter(ImageFilter.GaussianBlur(radius=1.0)), dtype=np.float32) / 255.0
    wall -= holes[:, :, None] * 40.0

    # Hairline concrete cracks
    crack_im = Image.new("L", (W, H), 0)
    cdr = ImageDraw.Draw(crack_im)
    for _ in range(20):
        cx = float(rng.uniform(40, W - 40))
        cy = float(rng.uniform(20, H - 140))
        pts = [(cx, cy)]
        for _s in range(int(rng.integers(6, 16))):
            cx += float(rng.uniform(-16, 16))
            cy += float(rng.uniform(10, 34))
            pts.append((cx, cy))
        cdr.line(pts, fill=int(rng.integers(90, 165)), width=int(rng.choice([1, 1, 2])))
    cracks = np.asarray(crack_im, dtype=np.float32) / 255.0
    wall -= cracks[:, :, None] * 48.0

    grain = (base_n - 0.5) * 0.7 + (fine_n - 0.5) * 0.5
    return np.clip(wall, 18.0, 235.0), grain


# ---------------------------------------------------------------------------
# Hand-Built Procedural Wildstyle & Bubble Letter Geometry Engine
# ---------------------------------------------------------------------------
# Every glyph returns (strokes, cutlines):
#   strokes: list of ("bar"|"curve"|"ring", ...)
#   cutlines: list of internal graffiti crease polylines [(nx, ny), ...] drawn in ink inside the letter
#             so bubble & wildstyle Hangul syllables read with razor-sharp authenticity!

GlyphStroke = tuple
Cutline = list[tuple[float, float]]


def get_glyph_geometry(ch: str, style: str = "wild") -> tuple[list[GlyphStroke], list[Cutline]]:
    b = 1.15 if style == "bubble" else 1.0

    # ---- HANGUL SYLLABLES ----
    if ch == "정":
        strokes = [
            ("bar", [(0.04, 0.14, 0.21 * b), (0.35, 0.08, 0.23 * b), (0.63, 0.13, 0.22 * b)]),
            ("curve", [(0.35, 0.16), (0.23, 0.36), (0.04, 0.56)], 0.20 * b, 0.24 * b),
            ("curve", [(0.38, 0.20), (0.50, 0.38), (0.62, 0.54)], 0.19 * b, 0.23 * b),
            ("bar", [(0.56, 0.33, 0.18 * b), (0.82, 0.30, 0.20 * b)]),
            ("bar", [(0.84, 0.04, 0.23 * b), (0.80, 0.32, 0.21 * b), (0.85, 0.58, 0.24 * b)]),
            ("ring", 0.49, 0.81, 0.33, 0.17, 0.17 * b, -5.0),
        ]
        cuts = [
            [(0.66, 0.18), (0.66, 0.54)],  # separate ㅈ from ㅣ
            [(0.22, 0.63), (0.78, 0.62)],  # separate top from bottom ㅇ
        ]
        return strokes, cuts

    if ch == "하":
        strokes = [
            ("bar", [(0.22, 0.08, 0.18 * b), (0.50, 0.05, 0.20 * b)]),
            ("bar", [(0.04, 0.24, 0.19 * b), (0.35, 0.20, 0.20 * b), (0.63, 0.23, 0.19 * b)]),
            ("ring", 0.34, 0.56, 0.25, 0.22, 0.17 * b, 4.0),
            ("bar", [(0.81, 0.05, 0.22 * b), (0.77, 0.48, 0.20 * b), (0.82, 0.94, 0.24 * b)]),
            ("bar", [(0.79, 0.47, 0.19 * b), (1.03, 0.42, 0.22 * b)]),
        ]
        cuts = [
            [(0.12, 0.32), (0.58, 0.31)],  # crisp crease between ㅎ brow & ㅇ
            [(0.64, 0.16), (0.63, 0.86)],  # crisp crease separating ㅎ from ㅏ
        ]
        return strokes, cuts

    if ch == "동":
        strokes = [
            ("bar", [(0.14, 0.10, 0.20 * b), (0.50, 0.06, 0.20 * b), (0.88, 0.09, 0.22 * b)]),
            ("bar", [(0.17, 0.11, 0.21 * b), (0.13, 0.30, 0.20 * b), (0.16, 0.46, 0.21 * b)]),
            ("bar", [(0.14, 0.45, 0.19 * b), (0.52, 0.42, 0.19 * b), (0.89, 0.45, 0.21 * b)]),
            ("bar", [(0.50, 0.44, 0.19 * b), (0.50, 0.62, 0.20 * b)]),
            ("bar", [(0.02, 0.61, 0.20 * b), (0.50, 0.58, 0.19 * b), (0.98, 0.61, 0.22 * b)]),
            ("ring", 0.51, 0.83, 0.33, 0.16, 0.16 * b, -4.0),
        ]
        cuts = [
            [(0.32, 0.28), (0.88, 0.27)],  # inside mouth of ㄷ
            [(0.12, 0.53), (0.40, 0.53)],  # crease above ㅗ left wing
            [(0.60, 0.53), (0.88, 0.53)],  # crease above ㅗ right wing
            [(0.18, 0.69), (0.84, 0.69)],  # crease above bottom ㅇ
        ]
        return strokes, cuts

    if ch == "안":
        strokes = [
            ("ring", 0.33, 0.33, 0.26, 0.23, 0.18 * b, -7.0),
            ("bar", [(0.76, 0.04, 0.23 * b), (0.72, 0.36, 0.21 * b), (0.76, 0.65, 0.23 * b)]),
            ("bar", [(0.74, 0.33, 0.19 * b), (1.03, 0.28, 0.23 * b)]),
            ("bar", [(0.18, 0.63, 0.22 * b), (0.15, 0.90, 0.24 * b)]),
            ("bar", [(0.15, 0.89, 0.22 * b), (0.55, 0.86, 0.21 * b), (0.94, 0.89, 0.25 * b)]),
        ]
        cuts = [
            [(0.60, 0.12), (0.60, 0.62)],  # separate ㅇ from ㅏ
            [(0.28, 0.66), (0.84, 0.68)],  # separate top from ㄴ cradle
        ]
        return strokes, cuts

    if ch == "강":
        strokes = [
            ("bar", [(0.05, 0.12, 0.21 * b), (0.34, 0.08, 0.22 * b), (0.58, 0.12, 0.22 * b)]),
            ("curve", [(0.55, 0.14), (0.48, 0.36), (0.18, 0.55)], 0.21 * b, 0.24 * b),
            ("bar", [(0.80, 0.04, 0.23 * b), (0.77, 0.34, 0.20 * b), (0.80, 0.60, 0.23 * b)]),
            ("bar", [(0.78, 0.33, 0.19 * b), (1.03, 0.28, 0.23 * b)]),
            ("ring", 0.49, 0.81, 0.34, 0.17, 0.17 * b, 4.0),
        ]
        cuts = [
            [(0.64, 0.14), (0.64, 0.56)],  # separate ㄱ from ㅏ
            [(0.20, 0.64), (0.82, 0.64)],  # separate top from bottom ㅇ
        ]
        return strokes, cuts

    if ch == "남":
        strokes = [
            ("bar", [(0.14, 0.09, 0.22 * b), (0.11, 0.47, 0.23 * b)]),
            ("bar", [(0.11, 0.46, 0.21 * b), (0.40, 0.44, 0.20 * b), (0.60, 0.41, 0.21 * b)]),
            ("bar", [(0.79, 0.04, 0.23 * b), (0.76, 0.33, 0.21 * b), (0.79, 0.56, 0.23 * b)]),
            ("bar", [(0.77, 0.29, 0.19 * b), (1.02, 0.25, 0.23 * b)]),
            ("bar", [(0.15, 0.66, 0.19 * b), (0.86, 0.64, 0.20 * b)]),
            ("bar", [(0.17, 0.66, 0.20 * b), (0.15, 0.92, 0.21 * b)]),
            ("bar", [(0.84, 0.65, 0.20 * b), (0.86, 0.92, 0.21 * b)]),
            ("bar", [(0.14, 0.91, 0.20 * b), (0.87, 0.90, 0.21 * b)]),
        ]
        cuts = [
            [(0.64, 0.10), (0.64, 0.54)],  # separate ㄴ from ㅏ
            [(0.18, 0.57), (0.84, 0.57)],  # separate top from ㅁ
        ]
        return strokes, cuts

    if ch == "회":
        strokes = [
            ("bar", [(0.22, 0.08, 0.17 * b), (0.48, 0.05, 0.19 * b)]),
            ("bar", [(0.05, 0.23, 0.18 * b), (0.34, 0.19, 0.19 * b), (0.62, 0.22, 0.18 * b)]),
            ("ring", 0.34, 0.47, 0.23, 0.17, 0.15 * b, -3.0),
            ("bar", [(0.35, 0.63, 0.18 * b), (0.35, 0.82, 0.20 * b)]),
            ("bar", [(0.02, 0.83, 0.19 * b), (0.36, 0.79, 0.19 * b), (0.69, 0.82, 0.20 * b)]),
            ("bar", [(0.85, 0.05, 0.22 * b), (0.81, 0.50, 0.20 * b), (0.86, 0.94, 0.24 * b)]),
        ]
        cuts = [
            [(0.10, 0.30), (0.58, 0.29)],  # ㅎ brow crease
            [(0.12, 0.67), (0.58, 0.67)],  # ㅇ vs ㅗ crease
            [(0.70, 0.12), (0.69, 0.90)],  # crisp crease separating ㅎ+ㅗ from tall ㅣ!
        ]
        return strokes, cuts

    if ch == "낙":
        strokes = [
            ("bar", [(0.14, 0.09, 0.20 * b), (0.11, 0.45, 0.21 * b)]),
            ("bar", [(0.11, 0.45, 0.20 * b), (0.57, 0.41, 0.20 * b)]),
            ("bar", [(0.79, 0.05, 0.21 * b), (0.76, 0.53, 0.21 * b)]),
            ("bar", [(0.77, 0.28, 0.18 * b), (1.00, 0.24, 0.20 * b)]),
            ("bar", [(0.16, 0.66, 0.19 * b), (0.84, 0.63, 0.20 * b)]),
            ("bar", [(0.81, 0.65, 0.20 * b), (0.78, 0.94, 0.22 * b)]),
        ]
        cuts = [
            [(0.64, 0.10), (0.64, 0.52)],
            [(0.16, 0.56), (0.84, 0.56)],
        ]
        return strokes, cuts

    if ch == "봄":
        strokes = [
            ("bar", [(0.18, 0.06, 0.18 * b), (0.16, 0.44, 0.19 * b)]),
            ("bar", [(0.80, 0.06, 0.18 * b), (0.82, 0.44, 0.19 * b)]),
            ("bar", [(0.16, 0.25, 0.17 * b), (0.82, 0.24, 0.17 * b)]),
            ("bar", [(0.15, 0.43, 0.18 * b), (0.83, 0.43, 0.18 * b)]),
            ("bar", [(0.49, 0.44, 0.18 * b), (0.49, 0.59, 0.19 * b)]),
            ("bar", [(0.05, 0.59, 0.19 * b), (0.95, 0.58, 0.19 * b)]),
            ("bar", [(0.18, 0.72, 0.17 * b), (0.82, 0.71, 0.17 * b)]),
            ("bar", [(0.19, 0.72, 0.18 * b), (0.18, 0.94, 0.18 * b)]),
            ("bar", [(0.81, 0.72, 0.18 * b), (0.82, 0.94, 0.18 * b)]),
            ("bar", [(0.18, 0.93, 0.18 * b), (0.83, 0.93, 0.18 * b)]),
        ]
        cuts = [
            [(0.34, 0.15), (0.66, 0.15)],  # ㅂ top notch
            [(0.34, 0.34), (0.66, 0.34)],  # ㅂ inner hole crease
            [(0.12, 0.51), (0.38, 0.51)],  # ㅗ left notch
            [(0.62, 0.51), (0.88, 0.51)],  # ㅗ right notch
            [(0.20, 0.66), (0.80, 0.66)],  # ㅗ vs ㅁ crease
            [(0.36, 0.83), (0.64, 0.83)],  # ㅁ center slit
        ]
        return strokes, cuts

    # ---- LATIN WILDSTYLE & BUBBLE LETTERS (HEAVY CHUNKY GRAFFITI PROPORTIONS!) ----
    if ch == "A":
        return (
            [
                ("bar", [(0.02, 0.94, 0.31 * b), (0.24, 0.46, 0.27 * b), (0.50, 0.05, 0.25 * b)]),
                ("bar", [(0.50, 0.05, 0.25 * b), (0.76, 0.48, 0.28 * b), (0.98, 0.94, 0.32 * b)]),
                ("bar", [(0.14, 0.62, 0.25 * b), (0.52, 0.55, 0.24 * b), (0.86, 0.61, 0.26 * b)]),
            ],
            [[(0.42, 0.38), (0.58, 0.38)]],
        )
    if ch == "N":
        return (
            [
                ("bar", [(0.13, 0.94, 0.30 * b), (0.10, 0.48, 0.26 * b), (0.15, 0.06, 0.30 * b)]),
                ("bar", [(0.16, 0.09, 0.26 * b), (0.50, 0.50, 0.26 * b), (0.84, 0.91, 0.28 * b)]),
                ("bar", [(0.86, 0.94, 0.30 * b), (0.83, 0.46, 0.26 * b), (0.89, 0.05, 0.31 * b)]),
            ],
            [[(0.28, 0.42), (0.28, 0.82)], [(0.72, 0.16), (0.72, 0.56)]],
        )
    if ch == "D":
        return (
            [
                ("bar", [(0.16, 0.06, 0.30 * b), (0.13, 0.52, 0.27 * b), (0.16, 0.94, 0.31 * b)]),
                ("curve", [(0.16, 0.09), (0.76, 0.12), (0.94, 0.50), (0.76, 0.88), (0.16, 0.92)], 0.26 * b, 0.29 * b),
            ],
            [[(0.42, 0.36), (0.42, 0.64)]],
        )
    if ch == "O":
        return (
            [("ring", 0.50, 0.50, 0.38, 0.42, 0.29 * b, -8.0)],
            [[(0.46, 0.38), (0.54, 0.62)]],
        )
    if ch == "G":
        return (
            [
                ("curve", [(0.88, 0.20), (0.54, 0.05), (0.14, 0.24), (0.10, 0.68), (0.46, 0.94), (0.89, 0.82), (0.89, 0.52)], 0.27 * b, 0.30 * b),
                ("bar", [(0.48, 0.53, 0.25 * b), (0.96, 0.50, 0.28 * b)]),
            ],
            [[(0.46, 0.36), (0.86, 0.36)]],
        )
    if ch == "J":
        return (
            [
                ("bar", [(0.22, 0.09, 0.27 * b), (0.88, 0.05, 0.30 * b)]),
                ("curve", [(0.68, 0.08), (0.64, 0.62), (0.44, 0.92), (0.08, 0.78)], 0.28 * b, 0.31 * b),
            ],
            [],
        )
    if ch == "E":
        return (
            [
                ("bar", [(0.16, 0.06, 0.30 * b), (0.13, 0.50, 0.27 * b), (0.17, 0.94, 0.31 * b)]),
                ("bar", [(0.16, 0.09, 0.26 * b), (0.92, 0.06, 0.28 * b)]),
                ("bar", [(0.15, 0.50, 0.25 * b), (0.80, 0.46, 0.26 * b)]),
                ("bar", [(0.16, 0.92, 0.27 * b), (0.94, 0.89, 0.29 * b)]),
            ],
            [[(0.36, 0.30), (0.84, 0.29)], [(0.36, 0.70), (0.84, 0.69)]],
        )
    if ch == "H":
        return (
            [
                ("bar", [(0.15, 0.05, 0.30 * b), (0.12, 0.52, 0.27 * b), (0.15, 0.95, 0.31 * b)]),
                ("bar", [(0.85, 0.05, 0.30 * b), (0.81, 0.52, 0.27 * b), (0.86, 0.95, 0.31 * b)]),
                ("bar", [(0.14, 0.50, 0.26 * b), (0.50, 0.46, 0.25 * b), (0.86, 0.51, 0.27 * b)]),
            ],
            [[(0.40, 0.16), (0.40, 0.36)], [(0.60, 0.64), (0.60, 0.86)]],
        )
    if ch == "K":
        return (
            [
                ("bar", [(0.16, 0.06, 0.28 * b), (0.14, 0.94, 0.28 * b)]),
                ("curve", [(0.88, 0.07), (0.46, 0.44), (0.18, 0.52)], 0.26 * b, 0.24 * b),
                ("curve", [(0.34, 0.46), (0.64, 0.72), (0.94, 0.94)], 0.24 * b, 0.29 * b),
            ],
            [],
        )
    if ch == "1":
        return (
            [
                ("bar", [(0.24, 0.24, 0.24 * b), (0.56, 0.07, 0.26 * b)]),
                ("bar", [(0.55, 0.07, 0.27 * b), (0.52, 0.93, 0.29 * b)]),
                ("bar", [(0.20, 0.92, 0.25 * b), (0.86, 0.91, 0.26 * b)]),
            ],
            [],
        )
    if ch == "8":
        return (
            [
                ("ring", 0.50, 0.29, 0.30, 0.22, 0.22 * b, -4.0),
                ("ring", 0.50, 0.72, 0.34, 0.24, 0.23 * b, 4.0),
            ],
            [[(0.24, 0.50), (0.76, 0.50)]],
        )
    if ch == "4":
        return (
            [
                ("bar", [(0.66, 0.06, 0.26 * b), (0.64, 0.94, 0.27 * b)]),
                ("curve", [(0.62, 0.10), (0.34, 0.42), (0.10, 0.64)], 0.24 * b, 0.25 * b),
                ("bar", [(0.10, 0.64, 0.25 * b), (0.92, 0.61, 0.26 * b)]),
            ],
            [],
        )
    return ([("ring", 0.5, 0.5, 0.35, 0.35, 0.22 * b, 0.0)], [])


def _draw_capsule_ribbon(
    dr: ImageDraw.ImageDraw,
    pts_w: list[tuple[float, float, float]],
    chisel: bool = False,
) -> None:
    if len(pts_w) < 2:
        return
    for i in range(len(pts_w) - 1):
        x0, y0, r0 = pts_w[i]
        x1, y1, r1 = pts_w[i + 1]
        dx = x1 - x0
        dy = y1 - y0
        dist = math.hypot(dx, dy)
        if dist < 1e-4:
            dr.ellipse((x0 - r0, y0 - r0, x0 + r0, y0 + r0), fill=255)
            continue
        nx = -dy / dist
        ny = dx / dist
        poly = [
            (x0 + nx * r0, y0 + ny * r0),
            (x1 + nx * r1, y1 + ny * r1),
            (x1 - nx * r1, y1 - ny * r1),
            (x0 - nx * r0, y0 - ny * r0),
        ]
        dr.polygon(poly, fill=255)
        if chisel:
            # Sharp angular wildstyle beveled flares (NOT puffy marshmallow caps!)
            tx, ty = dx / dist, dy / dist
            if i == 0:
                cap0 = [
                    (x0 + nx * r0 * 1.24, y0 + ny * r0 * 1.24),
                    (x0 - tx * r0 * 0.92 + nx * r0 * 0.48, y0 - ty * r0 * 0.92 + ny * r0 * 0.48),
                    (x0 - tx * r0 * 0.40 - nx * r0 * 1.10, y0 - ty * r0 * 0.40 - ny * r0 * 1.10),
                    (x0 - nx * r0, y0 - ny * r0),
                ]
                dr.polygon(cap0, fill=255)
            if i == len(pts_w) - 2:
                cap1 = [
                    (x1 + nx * r1, y1 + ny * r1),
                    (x1 + tx * r1 * 0.96 + nx * r1 * 0.98, y1 + ty * r1 * 0.96 + ny * r1 * 0.98),
                    (x1 + tx * r1 * 0.56 - nx * r1 * 0.48, y1 + ty * r1 * 0.56 - ny * r1 * 0.48),
                    (x1 - nx * r1 * 1.22, y1 - ny * r1 * 1.22),
                ]
                dr.polygon(cap1, fill=255)
            # Crisp octagonal joint
            dr.polygon(
                [
                    (x0 + nx * r0 * 0.95, y0 + ny * r0 * 0.95),
                    (x0 + tx * r0 * 0.72 + nx * r0 * 0.72, y0 + ty * r0 * 0.72 + ny * r0 * 0.72),
                    (x0 - nx * r0 * 0.95, y0 - ny * r0 * 0.95),
                    (x0 - tx * r0 * 0.72 - nx * r0 * 0.72, y0 - ty * r0 * 0.72 - ny * r0 * 0.72),
                ],
                fill=255,
            )
        else:
            dr.ellipse((x0 - r0, y0 - r0, x0 + r0, y0 + r0), fill=255)
            dr.ellipse((x1 - r1, y1 - r1, x1 + r1, y1 + r1), fill=255)


def _draw_arrow(
    dr: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    width: float,
    head_len: float,
) -> None:
    curve = sample_catmull_rom(pts, samples_per_seg=14)
    n = len(curve)
    pts_w = []
    for i, (px, py) in enumerate(curve):
        t = i / max(1, n - 1)
        r = width * (0.58 - 0.24 * t)
        pts_w.append((px, py, max(3.5, r)))
    _draw_capsule_ribbon(dr, pts_w, chisel=True)
    if n >= 2:
        x1, y1 = curve[-1]
        x0, y0 = curve[-min(4, n)]
        dx, dy = x1 - x0, y1 - y0
        d = max(1e-4, math.hypot(dx, dy))
        tx, ty = dx / d, dy / d
        nx, ny = -ty, tx
        tip = (x1 + tx * head_len * 1.05, y1 + ty * head_len * 1.05)
        wing_l = (x1 - tx * head_len * 0.36 + nx * head_len * 0.68, y1 - ty * head_len * 0.36 + ny * head_len * 0.68)
        notch = (x1 - tx * head_len * 0.04, y1 - ty * head_len * 0.04)
        wing_r = (x1 - tx * head_len * 0.36 - nx * head_len * 0.68, y1 - ty * head_len * 0.36 - ny * head_len * 0.68)
        dr.polygon([tip, wing_l, notch, wing_r], fill=255)


def render_glyph_mask(
    ch: str,
    buf_w: int,
    buf_h: int,
    cx: float,
    cy: float,
    glyph_w: float,
    glyph_h: float,
    angle_deg: float,
    shear_x: float,
    style: str,
    rng: np.random.Generator,
    extra_arrows: list[tuple[list[tuple[float, float]], float, float]] | None = None,
) -> tuple[np.ndarray, np.ndarray]:
    """Returns (silhouette_mask uint8, internal_cutline_mask uint8)."""
    mask = Image.new("L", (buf_w, buf_h), 0)
    dr = ImageDraw.Draw(mask)
    cut_img = Image.new("L", (buf_w, buf_h), 0)
    cdr = ImageDraw.Draw(cut_img)

    strokes, cuts = get_glyph_geometry(ch, style=style)
    ang = math.radians(angle_deg)
    ca, sa = math.cos(ang), math.sin(ang)

    def xform(nx: float, ny: float) -> tuple[float, float]:
        lx = (nx - 0.5) * glyph_w
        ly = (ny - 0.5) * glyph_h
        lx += shear_x * (-ly)
        rx = lx * ca - ly * sa
        ry = lx * sa + ly * ca
        return (cx + rx, cy + ry)

    scale_r = min(glyph_w, glyph_h) * 0.5
    chisel = style == "wild"

    for st in strokes:
        kind = st[0]
        if kind == "bar":
            pts_w = []
            for nx, ny, wr in st[1]:
                jx = nx + float(rng.uniform(-0.012, 0.012))
                jy = ny + float(rng.uniform(-0.012, 0.012))
                px, py = xform(jx, jy)
                pts_w.append((px, py, wr * scale_r))
            _draw_capsule_ribbon(dr, pts_w, chisel=chisel)
        elif kind == "curve":
            raw_pts = [xform(nx, ny) for (nx, ny) in st[1]]
            sampled = sample_catmull_rom(raw_pts, samples_per_seg=12)
            w0, w1 = st[2] * scale_r, st[3] * scale_r
            pts_w = []
            for i, (px, py) in enumerate(sampled):
                t = i / max(1, len(sampled) - 1)
                pts_w.append((px, py, w0 * (1.0 - t) + w1 * t))
            _draw_capsule_ribbon(dr, pts_w, chisel=chisel)
        elif kind == "ring":
            _, rcx, rcy, rrx, rry, wr, rtilt = st
            steps = 28
            ring_pts = []
            ta = math.radians(rtilt)
            cta, sta = math.cos(ta), math.sin(ta)
            for i in range(steps + 1):
                a = math.tau * (i / steps)
                ex = math.cos(a) * rrx
                ey = math.sin(a) * rry * (1.06 if math.sin(a) > 0 else 0.94)
                nx = rcx + ex * cta - ey * sta
                ny = rcy + ex * sta + ey * cta
                px, py = xform(nx, ny)
                thick = wr * scale_r * (1.12 if math.sin(a) > 0.2 else 0.90)
                ring_pts.append((px, py, thick))
            _draw_capsule_ribbon(dr, ring_pts, chisel=False)

    if style == "wild" and extra_arrows:
        for arr_pts_norm, arr_w_rel, head_rel in extra_arrows:
            arr_pts = [xform(nx, ny) for (nx, ny) in arr_pts_norm]
            _draw_arrow(dr, arr_pts, arr_w_rel * scale_r, head_rel * scale_r)

    # Draw crisp internal graffiti cutlines (bubble pinch-creases & wildstyle bar overlaps)
    cut_w = max(3, int(min(glyph_w, glyph_h) * (0.048 if style == "bubble" else 0.036)))
    for cl in cuts:
        cpts = [xform(nx, ny) for (nx, ny) in cl]
        cdr.line(cpts, fill=255, width=cut_w)
        # Round cutline ends
        for px, py in (cpts[0], cpts[-1]):
            r = cut_w * 0.5
            cdr.ellipse((px - r, py - r, px + r, py + r), fill=255)

    m_arr = np.asarray(mask, dtype=np.uint8)
    c_arr = np.minimum(np.asarray(cut_img, dtype=np.uint8), m_arr)
    return m_arr, c_arr


def make_multi_gradient(
    h: int,
    w: int,
    stops: list[tuple[float, tuple[int, int, int]]],
    angle_deg: float = 0.0,
) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ang = math.radians(angle_deg)
    t = (yy / max(1.0, h - 1.0)) * math.cos(ang) + (xx / max(1.0, w - 1.0)) * math.sin(ang)
    t = (t - t.min()) / max(1e-5, float(t.max() - t.min()))
    out = np.zeros((h, w, 3), dtype=np.float32)
    for idx in range(len(stops) - 1):
        t0, c0 = stops[idx]
        t1, c1 = stops[idx + 1]
        m = (t >= t0) & (t <= t1 if idx == len(stops) - 2 else t < t1)
        lt = np.clip((t - t0) / max(1e-5, t1 - t0), 0.0, 1.0)
        for c in range(3):
            out[:, :, c] = np.where(m, c0[c] * (1.0 - lt) + c1[c] * lt, out[:, :, c])
    return out


def render_graffiti_piece(
    canvas: np.ndarray,
    text: str,
    cx: float,
    cy: float,
    letter_w: float,
    letter_h: float,
    style: str,
    fill_stops: list[tuple[float, tuple[int, int, int]]],
    extrude_stops: list[tuple[float, tuple[int, int, int]]],
    forcefield_col: tuple[int, int, int],
    outline_col: tuple[int, int, int],
    rng: np.random.Generator,
    tilt_deg: float = 0.0,
    overlap: float = 0.17,
    extrude_vec: tuple[float, float] = (20.0, 24.0),
    outline_px: int = 8,
    forcefield_px: int = 16,
    aura_col: tuple[int, int, int] | None = None,
    drips: int = 14,
    fill_pattern: str = "wave",
    wild_arrows: bool = True,
    alpha_mult: float = 1.0,
) -> dict:
    n_chars = len(text)
    step_x = letter_w * (1.0 - overlap)
    total_w = letter_w + (n_chars - 1) * step_x
    pad = int(max(letter_w, letter_h) * 0.72) + max(abs(int(extrude_vec[0])), abs(int(extrude_vec[1]))) + 60
    buf_w = int(total_w + pad * 2)
    buf_h = int(letter_h * 1.45 + pad * 2)
    bx0 = int(cx - buf_w * 0.5)
    by0 = int(cy - buf_h * 0.5)

    # 1. Background overspray aura
    if aura_col is not None and alpha_mult > 0.6:
        draw_spray_cloud(
            canvas,
            cx,
            cy,
            total_w * 0.62,
            letter_h * 0.72,
            aura_col,
            alpha=0.40 * alpha_mult,
            rng=rng,
            angle_deg=tilt_deg,
            speckle=0.38,
        )

    # 2. Build each letter's mask + internal cutlines
    letter_masks: list[np.ndarray] = []
    letter_cuts: list[np.ndarray] = []
    letter_centers: list[tuple[float, float]] = []
    ang_rad = math.radians(tilt_deg)
    ct, st_sin = math.cos(ang_rad), math.sin(ang_rad)

    for i, ch in enumerate(text):
        u = (i - (n_chars - 1) * 0.5) * step_x
        arch = -math.sin((i / max(1, n_chars - 1)) * math.pi) * (letter_h * 0.065) if n_chars >= 3 else 0.0
        bounce = float(rng.uniform(-letter_h * 0.05, letter_h * 0.05)) + arch
        lx = buf_w * 0.5 + u * ct - bounce * st_sin
        ly = buf_h * 0.5 + u * st_sin + bounce * ct
        ch_ang = tilt_deg + float(rng.uniform(-8.5, 8.5))
        shear = float(rng.uniform(-0.20, -0.08)) if style == "wild" else float(rng.uniform(-0.07, 0.07))
        scale_var = float(rng.uniform(0.96, 1.07))

        arrows_for_char = []
        if wild_arrows and style == "wild":
            if i == 0:
                arrows_for_char.append(([(0.12, 0.80), (-0.18, 0.95), (-0.44, 0.77)], 0.14, 0.36))
                arrows_for_char.append(([(0.15, 0.14), (-0.15, -0.07), (-0.38, 0.05)], 0.12, 0.29))
            if i == n_chars - 1:
                arrows_for_char.append(([(0.86, 0.18), (1.17, 0.01), (1.44, 0.16)], 0.14, 0.36))
                arrows_for_char.append(([(0.84, 0.84), (1.16, 0.97), (1.40, 0.79)], 0.13, 0.33))
            if i == n_chars // 2 and n_chars >= 3:
                arrows_for_char.append(([(0.52, 0.08), (0.65, -0.19), (0.88, -0.27)], 0.11, 0.28))

        lm, lc = render_glyph_mask(
            ch,
            buf_w,
            buf_h,
            lx,
            ly,
            letter_w * scale_var,
            letter_h * scale_var,
            ch_ang,
            shear,
            style,
            rng,
            extra_arrows=arrows_for_char,
        )
        letter_masks.append(lm)
        letter_cuts.append(lc)
        letter_centers.append((bx0 + lx, by0 + ly))

    union_mask = np.zeros((buf_h, buf_w), dtype=np.uint8)
    for lm in letter_masks:
        np.maximum(union_mask, lm, out=union_mask)

    # 3. Deep 3D Block Extrusion
    edx, edy = extrude_vec
    steps = max(10, int(math.hypot(edx, edy) * 0.88))
    ext_depth = np.zeros((buf_h, buf_w), dtype=np.float32)
    ext_mask = np.zeros((buf_h, buf_w), dtype=np.uint8)
    union_for_ext = dilate_mask(union_mask, max(2, outline_px // 2))

    for s in range(steps, 0, -1):
        t = s / steps
        sx = int(round(edx * t))
        sy = int(round(edy * t))
        shifted = np.zeros_like(union_for_ext)
        src_x0 = max(0, -sx)
        src_y0 = max(0, -sy)
        dst_x0 = max(0, sx)
        dst_y0 = max(0, sy)
        cw = buf_w - abs(sx)
        ch_h = buf_h - abs(sy)
        if cw > 0 and ch_h > 0:
            shifted[dst_y0 : dst_y0 + ch_h, dst_x0 : dst_x0 + cw] = union_for_ext[
                src_y0 : src_y0 + ch_h, src_x0 : src_x0 + cw
            ]
            hit = shifted > 120
            ext_depth[hit] = t
            np.maximum(ext_mask, shifted, out=ext_mask)

    full_body = np.maximum(union_mask, ext_mask)

    # 4. Outer Force-Field / Keyline
    ff_solid = dilate_mask(full_body, outline_px + forcefield_px)
    ff_soft = blur_mask(dilate_mask(full_body, outline_px + forcefield_px + 8), radius=7.0)
    alpha_composite_color(canvas, forcefield_col, ff_soft * 0.42 * alpha_mult, bx0, by0)
    alpha_composite_color(canvas, forcefield_col, (ff_solid.astype(np.float32) / 255.0) * 0.92 * alpha_mult, bx0, by0)

    # 5. Outer Dark Outline around 3D extrusion
    ext_outline = dilate_mask(ext_mask, max(3, int(outline_px * 0.72)))
    alpha_composite_color(canvas, outline_col, (ext_outline.astype(np.float32) / 255.0) * alpha_mult, bx0, by0)

    # 6. Shaded 3D Extrusion Fill
    ext_grad_v = make_multi_gradient(buf_h, buf_w, extrude_stops, angle_deg=18.0)
    depth_shade = (1.0 - 0.44 * ext_depth)[:, :, None]
    ext_rgb = np.clip(ext_grad_v * depth_shade, 0.0, 255.0)
    alpha_composite_rgb(canvas, ext_rgb, (ext_mask.astype(np.float32) / 255.0) * alpha_mult, bx0, by0)

    # 7. Multi-Stop Spray-Painted Internal Fill
    fill_rgb = make_multi_gradient(buf_h, buf_w, fill_stops, angle_deg=tilt_deg * 0.6)
    yy_l, xx_l = np.mgrid[0:buf_h, 0:buf_w].astype(np.float32)
    ny_l = yy_l / max(1.0, buf_h - 1.0)
    nx_l = xx_l / max(1.0, buf_w - 1.0)

    spray_tex = value_noise(buf_h, buf_w, max(8, buf_h // 7), max(8, buf_w // 7), rng)
    fill_rgb += (spray_tex[:, :, None] - 0.5) * 24.0

    if fill_pattern == "wave":
        wave_y = 0.50 + 0.06 * np.sin(nx_l * 16.0 + 0.8)
        band = np.exp(-0.5 * ((ny_l - wave_y) / 0.030) ** 2)
        dark_band = np.exp(-0.5 * ((ny_l - (wave_y + 0.044)) / 0.017) ** 2)
        fill_rgb = fill_rgb * (1.0 - 0.36 * dark_band[:, :, None]) + 255.0 * (0.48 * band[:, :, None])
    elif fill_pattern == "bubbles":
        bub = Image.new("L", (buf_w, buf_h), 0)
        bdr = ImageDraw.Draw(bub)
        for _ in range(52):
            px = float(rng.uniform(pad * 0.5, buf_w - pad * 0.5))
            py = float(rng.uniform(pad * 0.4, buf_h - pad * 0.4))
            rr = float(rng.uniform(5, 20))
            bdr.ellipse((px - rr, py - rr, px + rr, py + rr), fill=int(rng.integers(110, 210)))
        bub_a = blur_mask(np.asarray(bub, dtype=np.uint8), radius=2.2)
        fill_rgb = fill_rgb * (1.0 - 0.22 * bub_a[:, :, None]) + 255.0 * (0.38 * bub_a[:, :, None])
    elif fill_pattern == "shards":
        sh_im = Image.new("L", (buf_w, buf_h), 0)
        sdr = ImageDraw.Draw(sh_im)
        for _ in range(18):
            px = float(rng.uniform(pad * 0.4, buf_w - pad * 0.4))
            py = float(rng.uniform(pad * 0.4, buf_h - pad * 0.4))
            dx1, dy1 = float(rng.uniform(35, 110)), float(rng.uniform(-45, 45))
            dx2, dy2 = float(rng.uniform(-30, 60)), float(rng.uniform(25, 70))
            sdr.polygon([(px, py), (px + dx1, py + dy1), (px + dx2, py + dy2)], fill=int(rng.integers(90, 175)))
        sh_a = blur_mask(np.asarray(sh_im, dtype=np.uint8), radius=1.8)
        fill_rgb = fill_rgb + 88.0 * sh_a[:, :, None]

    fill_rgb = np.clip(fill_rgb, 0.0, 255.0)

    # 8. Composite Individual Overlapping Letters + Internal Cutlines + Glossy Shines
    order = list(range(n_chars))
    if n_chars >= 3:
        mid = n_chars // 2
        order = [i for i in range(n_chars) if i != mid] + [mid]

    shine_inset = max(4, int(min(letter_w, letter_h) * 0.045))
    shine_thick = max(3, int(min(letter_w, letter_h) * 0.036))

    for idx in order:
        lm = letter_masks[idx]
        lc = letter_cuts[idx]

        # Crisp dark outline around each letter (creates real overlap cutlines!)
        l_out = dilate_mask(lm, outline_px)
        alpha_composite_color(canvas, outline_col, (l_out.astype(np.float32) / 255.0) * alpha_mult, bx0, by0)

        # Plump inner bottom-right volume shading
        inner_e = erode_mask(lm, max(3, shine_inset))
        shifted_up_left = np.zeros_like(inner_e)
        sw = max(4, shine_thick + 3)
        shifted_up_left[:-sw, :-sw] = inner_e[sw:, sw:]
        inner_shade = (lm > 128) & (shifted_up_left < 128)
        shade_a = blur_mask((inner_shade.astype(np.uint8) * 255), radius=2.4) * (lm.astype(np.float32) / 255.0)

        l_fill = np.clip(fill_rgb * (1.0 - 0.34 * shade_a[:, :, None]), 0.0, 255.0)
        alpha_composite_rgb(canvas, l_fill, (lm.astype(np.float32) / 255.0) * alpha_mult, bx0, by0)

        # Glossy white spray highlight crescent along top-left curves
        shifted_dn_rt = np.zeros_like(inner_e)
        shifted_dn_rt[shine_thick:, shine_thick:] = inner_e[:-shine_thick, :-shine_thick]
        shine_raw = ((inner_e > 140) & (shifted_dn_rt < 120)).astype(np.uint8) * 255
        shine_a = blur_mask(shine_raw, radius=1.1) * (lm.astype(np.float32) / 255.0) * 0.90 * alpha_mult
        alpha_composite_color(canvas, (255, 255, 255), shine_a, bx0, by0)

        # Crisp dark internal graffiti cutlines (gives bubble/wildstyle Hangul unmistakable clarity!)
        if np.any(lc > 0):
            alpha_composite_color(canvas, outline_col, (lc.astype(np.float32) / 255.0) * 0.95 * alpha_mult, bx0, by0)

    # 9. Gravity Paint Drips from Letter Bottoms
    if drips > 0 and alpha_mult > 0.5:
        ys_hit, xs_hit = np.where(union_mask > 180)
        if len(xs_hit) > 20:
            unique_xs = np.unique(xs_hit)
            chosen_xs = rng.choice(unique_xs, size=min(drips, len(unique_xs)), replace=False)
            for dx_col in chosen_xs:
                col_ys = ys_hit[xs_hit == dx_col]
                bot_y = int(col_ys.max())
                wx = bx0 + float(dx_col)
                wy = by0 + float(bot_y)
                mode = rng.choice(["fill", "ff", "out"], p=[0.48, 0.32, 0.20])
                if mode == "fill":
                    c_arr = fill_rgb[min(buf_h - 1, bot_y), min(buf_w - 1, int(dx_col))]
                    dcol = (int(c_arr[0]), int(c_arr[1]), int(c_arr[2]))
                elif mode == "ff":
                    dcol = forcefield_col
                else:
                    dcol = outline_col
                dlen = float(rng.uniform(22.0, 96.0))
                dw = float(rng.uniform(2.0, 4.8))
                draw_paint_drip(canvas, wx, wy, dlen, dw, dcol, rng, alpha=0.88 * alpha_mult)

    # 10. Spray Splatters
    if alpha_mult > 0.6:
        for _ in range(4):
            sx = cx + float(rng.uniform(-total_w * 0.56, total_w * 0.56))
            sy = cy + float(rng.uniform(-letter_h * 0.58, letter_h * 0.58))
            scol = forcefield_col if rng.random() < 0.5 else fill_stops[0][1]
            draw_spray_splatter(canvas, sx, sy, float(rng.uniform(35, 95)), scol, int(rng.integers(24, 52)), rng, 0.80)

    return {"bbox": (bx0, by0, bx0 + buf_w, by0 + buf_h), "centers": letter_centers}


# ---------------------------------------------------------------------------
# Stylized Graffiti Characters Grown INTO the Letters (NOT Posters!)
# ---------------------------------------------------------------------------
def draw_korean_crane(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    scale: float,
    rng: np.random.Generator,
    part: str = "full",
) -> None:
    """Sweeping Korean Crane (학) interlocking with the upper wildstyle arrows of '정하동'."""
    w_box = int(680 * scale)
    h_box = int(380 * scale)
    x0 = int(cx - w_box * 0.5)
    y0 = int(cy - h_box * 0.5)
    im = Image.new("RGBA", (w_box, h_box), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)

    def pt(nx: float, ny: float) -> tuple[float, float]:
        return (nx * w_box, ny * h_box)

    ink = (18, 22, 34, 255)
    ice_white = (244, 250, 255, 255)
    sky_shade = (168, 212, 242, 255)
    deep_slate = (30, 38, 58, 255)
    crimson = (238, 44, 58, 255)
    cyan_rim = (72, 244, 234, 225)

    def thick_poly(pts: list[tuple[float, float]], fill: tuple[int, int, int, int], ow: int = 6) -> None:
        dr.polygon(pts, fill=fill)
        for i in range(len(pts)):
            dr.line([pts[i], pts[(i + 1) % len(pts)]], fill=ink, width=max(2, int(ow * scale)))

    if part in ("back", "full"):
        draw_spray_cloud(canvas, cx - 30 * scale, cy - 5 * scale, 240 * scale, 110 * scale, (64, 218, 238), 0.34, rng, -14)
        back_wing = [
            pt(0.46, 0.56),
            pt(0.32, 0.24),
            pt(0.10, 0.06),
            pt(0.03, 0.16),
            pt(0.16, 0.26),
            pt(0.06, 0.30),
            pt(0.20, 0.40),
            pt(0.12, 0.45),
            pt(0.28, 0.52),
            pt(0.40, 0.64),
        ]
        dr.polygon([(p[0] - 5 * scale, p[1] - 5 * scale) for p in back_wing], fill=cyan_rim)
        thick_poly(back_wing, sky_shade, ow=6)
        for tip_poly in [
            [pt(0.10, 0.06), pt(0.03, 0.16), pt(0.18, 0.22), pt(0.24, 0.15)],
            [pt(0.16, 0.26), pt(0.06, 0.30), pt(0.21, 0.37), pt(0.26, 0.30)],
            [pt(0.20, 0.40), pt(0.12, 0.45), pt(0.28, 0.50), pt(0.31, 0.42)],
        ]:
            thick_poly(tip_poly, deep_slate, ow=4)
        leg1 = [pt(0.34, 0.68), pt(0.12, 0.84), pt(0.05, 0.89)]
        leg2 = [pt(0.36, 0.72), pt(0.16, 0.90), pt(0.09, 0.95)]
        dr.line(leg1, fill=ink, width=max(4, int(9 * scale)))
        dr.line(leg2, fill=ink, width=max(4, int(8 * scale)))
        dr.line(leg1, fill=(58, 72, 92, 255), width=max(2, int(4 * scale)))

    if part in ("front", "full"):
        body = [
            pt(0.32, 0.66),
            pt(0.46, 0.52),
            pt(0.64, 0.50),
            pt(0.75, 0.44),
            pt(0.84, 0.32),
            pt(0.90, 0.28),
            pt(0.90, 0.35),
            pt(0.81, 0.48),
            pt(0.68, 0.64),
            pt(0.46, 0.74),
            pt(0.30, 0.75),
        ]
        dr.polygon([(p[0] + 4 * scale, p[1] - 4 * scale) for p in body], fill=cyan_rim)
        thick_poly(body, ice_white, ow=7)
        tail = [pt(0.35, 0.66), pt(0.22, 0.72), pt(0.18, 0.80), pt(0.32, 0.77), pt(0.44, 0.73)]
        thick_poly(tail, deep_slate, ow=5)
        neck_band = [pt(0.73, 0.47), pt(0.82, 0.36), pt(0.85, 0.39), pt(0.76, 0.52)]
        thick_poly(neck_band, deep_slate, ow=4)

        hx, hy = pt(0.87, 0.29)
        hr = 22 * scale
        dr.ellipse((hx - hr, hy - hr * 0.85, hx + hr, hy + hr * 0.85), fill=ice_white, outline=ink, width=max(3, int(6 * scale)))
        dr.pieslice((hx - hr * 0.9, hy - hr * 0.9, hx + hr * 0.85, hy + hr * 0.4), 195, 345, fill=crimson, outline=ink, width=max(2, int(4 * scale)))
        beak = [pt(0.90, 0.27), pt(0.99, 0.26), pt(0.90, 0.33)]
        thick_poly(beak, (248, 204, 68, 255), ow=4)
        ex, ey = pt(0.885, 0.285)
        dr.ellipse((ex - 5 * scale, ey - 5 * scale, ex + 5 * scale, ey + 5 * scale), fill=ink)
        dr.ellipse((ex - 2 * scale, ey - 3 * scale, ex + 1 * scale, ey), fill=(255, 255, 255, 255))

        front_wing = [
            pt(0.48, 0.56),
            pt(0.54, 0.28),
            pt(0.68, 0.08),
            pt(0.76, 0.12),
            pt(0.64, 0.25),
            pt(0.76, 0.22),
            pt(0.63, 0.36),
            pt(0.73, 0.36),
            pt(0.60, 0.48),
            pt(0.56, 0.62),
        ]
        dr.polygon([(p[0] - 5 * scale, p[1] - 4 * scale) for p in front_wing], fill=(255, 234, 72, 225))
        thick_poly(front_wing, ice_white, ow=7)
        for tip_poly in [
            [pt(0.68, 0.08), pt(0.76, 0.12), pt(0.66, 0.24), pt(0.60, 0.20)],
            [pt(0.68, 0.24), pt(0.76, 0.22), pt(0.65, 0.35), pt(0.60, 0.31)],
            [pt(0.64, 0.36), pt(0.73, 0.36), pt(0.61, 0.47), pt(0.57, 0.43)],
        ]:
            thick_poly(tip_poly, deep_slate, ow=4)
        dr.line([pt(0.51, 0.52), pt(0.64, 0.18)], fill=sky_shade, width=max(2, int(4 * scale)))
        dr.line([pt(0.53, 0.56), pt(0.63, 0.30)], fill=sky_shade, width=max(2, int(4 * scale)))

    paste_rgba_pil(canvas, im, x0, y0)
    if part in ("front", "full"):
        draw_fat_cap_whip(
            canvas,
            [(cx + 95 * scale, cy - 135 * scale), (cx + 185 * scale, cy - 155 * scale), (cx + 270 * scale, cy - 125 * scale)],
            10 * scale,
            2 * scale,
            (255, 255, 255),
            0.80,
            rng,
            glow_color=(72, 238, 240),
        )


def draw_hahoe_mask_and_can(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    scale: float,
    rng: np.random.Generator,
    part: str = "full",
) -> None:
    """
    Stylized Andong Hahoe Yangban Mask (하회탈) with full sculpted laughing face & iconic grin
    emerging right above/behind '안동', while its foreground hand grips an aerosol spray can
    blasting a glowing neon cyan-lime mist cloud right across '안동'!
    """
    if part in ("mask", "full"):
        draw_spray_cloud(canvas, cx, cy - 10 * scale, 210 * scale, 215 * scale, (255, 196, 48), 0.38, rng, -8)
        draw_spray_cloud(canvas, cx + 45 * scale, cy - 45 * scale, 150 * scale, 135 * scale, (48, 235, 212), 0.32, rng, 12)

        w_box = int(380 * scale)
        h_box = int(440 * scale)
        x0 = int(cx - w_box * 0.5)
        y0 = int(cy - h_box * 0.5)
        im = Image.new("RGBA", (w_box, h_box), (0, 0, 0, 0))
        dr = ImageDraw.Draw(im)

        def pt(nx: float, ny: float) -> tuple[float, float]:
            return (nx * w_box, ny * h_box)

        ink = (18, 16, 26, 255)
        wood_light = (250, 210, 134, 255)
        wood_mid = (224, 150, 72, 255)
        wood_dark = (162, 82, 40, 255)
        cheek_coral = (242, 108, 76, 200)
        rim_cyan = (62, 248, 224, 238)

        ctrl_face = [
            pt(0.50, 0.06),
            pt(0.75, 0.11),
            pt(0.89, 0.27),
            pt(0.91, 0.48),
            pt(0.84, 0.68),
            pt(0.74, 0.82),
            pt(0.62, 0.93),
            pt(0.49, 0.95),
            pt(0.36, 0.91),
            pt(0.24, 0.80),
            pt(0.14, 0.64),
            pt(0.10, 0.43),
            pt(0.16, 0.22),
            pt(0.30, 0.10),
        ]
        face_poly = sample_closed_catmull_rom(ctrl_face, samples_per_seg=6)

        dr.polygon([(p[0] - 9 * scale, p[1] - 6 * scale) for p in face_poly], fill=rim_cyan)
        dr.polygon([(p[0] + 12 * scale, p[1] + 14 * scale) for p in face_poly], fill=(24, 18, 44, 230))
        dr.polygon(face_poly, fill=wood_light)

        right_shade = sample_closed_catmull_rom(
            [
                pt(0.52, 0.08),
                pt(0.75, 0.12),
                pt(0.89, 0.28),
                pt(0.90, 0.48),
                pt(0.83, 0.68),
                pt(0.63, 0.91),
                pt(0.50, 0.93),
                pt(0.60, 0.66),
                pt(0.62, 0.40),
            ],
            samples_per_seg=5,
        )
        dr.polygon(right_shade, fill=wood_mid)

        # Warm coral spray-blush cheeks
        dr.ellipse((0.16 * w_box, 0.42 * h_box, 0.42 * w_box, 0.64 * h_box), fill=cheek_coral)
        dr.ellipse((0.58 * w_box, 0.42 * h_box, 0.84 * w_box, 0.64 * h_box), fill=cheek_coral)

        # Laughing cheekbone carve lines
        for curve_pts in [
            [pt(0.20, 0.34), pt(0.34, 0.28), pt(0.46, 0.34)],
            [pt(0.54, 0.34), pt(0.67, 0.28), pt(0.80, 0.34)],
        ]:
            dr.line(sample_catmull_rom(curve_pts, 10), fill=wood_dark, width=max(4, int(9 * scale)))

        # Bold arched eyebrows
        for brow in [
            [pt(0.17, 0.29), pt(0.30, 0.20), pt(0.45, 0.25)],
            [pt(0.55, 0.25), pt(0.70, 0.19), pt(0.83, 0.28)],
        ]:
            dr.line(sample_catmull_rom(brow, 12), fill=ink, width=max(6, int(14 * scale)))

        # Joyful crescent carved eyes
        for eye_pts in [
            [pt(0.21, 0.39), pt(0.33, 0.32), pt(0.44, 0.40), pt(0.33, 0.37)],
            [pt(0.56, 0.40), pt(0.68, 0.32), pt(0.80, 0.39), pt(0.68, 0.37)],
        ]:
            dr.polygon(eye_pts, fill=ink)

        # Iconic broad Yangban nose
        nose_shadow = [pt(0.46, 0.31), pt(0.56, 0.31), pt(0.62, 0.55), pt(0.51, 0.61), pt(0.41, 0.56)]
        dr.polygon(nose_shadow, fill=wood_dark)
        nose_top = [pt(0.47, 0.32), pt(0.54, 0.32), pt(0.57, 0.53), pt(0.49, 0.57), pt(0.44, 0.53)]
        dr.polygon(nose_top, fill=wood_light)
        dr.line([pt(0.47, 0.36), pt(0.47, 0.51)], fill=(255, 250, 232, 235), width=max(3, int(6 * scale)))

        # Big joyful grinning open mouth (clearly visible above '안동'!)
        mouth_outer = [
            pt(0.21, 0.62),
            pt(0.38, 0.68),
            pt(0.52, 0.69),
            pt(0.68, 0.67),
            pt(0.80, 0.60),
            pt(0.74, 0.77),
            pt(0.56, 0.84),
            pt(0.38, 0.83),
            pt(0.25, 0.75),
        ]
        dr.polygon(mouth_outer, fill=ink)
        teeth = [pt(0.30, 0.68), pt(0.50, 0.71), pt(0.71, 0.67), pt(0.68, 0.75), pt(0.50, 0.77), pt(0.33, 0.75)]
        dr.polygon(teeth, fill=(252, 246, 232, 255))
        dr.line([pt(0.22, 0.76), pt(0.36, 0.88), pt(0.64, 0.88), pt(0.78, 0.76)], fill=wood_dark, width=max(4, int(7 * scale)))

        for i in range(len(face_poly)):
            dr.line([face_poly[i], face_poly[(i + 1) % len(face_poly)]], fill=ink, width=max(5, int(10 * scale)))

        dr.arc((0.20 * w_box, 0.11 * h_box, 0.56 * w_box, 0.29 * h_box), 205, 315, fill=(255, 255, 245, 220), width=max(3, int(7 * scale)))
        paste_rgba_pil(canvas, im, x0, y0)

    if part in ("can", "full"):
        # Placed cleanly to the lower-right of '안동' so it frames '동' instead of covering it!
        can_cx = cx + 225 * scale
        can_cy = cy + 310 * scale
        w_b = int(250 * scale)
        h_b = int(250 * scale)
        x0 = int(can_cx - w_b * 0.5)
        y0 = int(can_cy - h_b * 0.5)

        # Billowing neon cyan + white aerosol spray mist blasting from nozzle toward '안동'
        noz_wx = can_cx - 42 * scale
        noz_wy = can_cy - 68 * scale
        draw_spray_cloud(canvas, noz_wx - 68 * scale, noz_wy - 50 * scale, 130 * scale, 76 * scale, (56, 248, 232), 0.74, rng, 32, speckle=0.45)
        draw_spray_cloud(canvas, noz_wx - 34 * scale, noz_wy - 26 * scale, 68 * scale, 42 * scale, (248, 255, 255), 0.82, rng, 32, speckle=0.35)
        draw_spray_splatter(canvas, noz_wx - 78 * scale, noz_wy - 58 * scale, 92 * scale, (192, 255, 76), 46, rng, 0.90)

        im = Image.new("RGBA", (w_b, h_b), (0, 0, 0, 0))
        dr = ImageDraw.Draw(im)
        ink = (16, 18, 26, 255)

        def pt(nx: float, ny: float) -> tuple[float, float]:
            return (nx * w_b, ny * h_b)

        can_body = [pt(0.28, 0.40), pt(0.58, 0.25), pt(0.84, 0.78), pt(0.54, 0.93)]
        dr.polygon([(p[0] + 5 * scale, p[1] + 5 * scale) for p in can_body], fill=(255, 234, 66, 240))
        dr.polygon(can_body, fill=(242, 62, 128, 255))
        band = [pt(0.35, 0.54), pt(0.65, 0.39), pt(0.75, 0.59), pt(0.45, 0.74)]
        dr.polygon(band, fill=(46, 226, 240, 255))
        dome = [pt(0.28, 0.40), pt(0.33, 0.28), pt(0.48, 0.21), pt(0.58, 0.25)]
        dr.polygon(dome, fill=(215, 226, 236, 255))
        cap = [pt(0.32, 0.28), pt(0.28, 0.20), pt(0.40, 0.14), pt(0.44, 0.22)]
        dr.polygon(cap, fill=(250, 252, 255, 255))
        nx, ny = pt(0.32, 0.21)
        dr.ellipse((nx - 5 * scale, ny - 5 * scale, nx + 5 * scale, ny + 5 * scale), fill=ink)
        dr.line([pt(0.37, 0.43), pt(0.58, 0.85)], fill=(255, 255, 255, 210), width=max(3, int(7 * scale)))

        for poly in (can_body, dome, cap):
            for i in range(len(poly)):
                dr.line([poly[i], poly[(i + 1) % len(poly)]], fill=ink, width=max(4, int(7 * scale)))

        glove = (250, 244, 228, 255)
        glove_sh = (212, 198, 178, 255)
        idx_f = [pt(0.41, 0.16), pt(0.56, 0.14), pt(0.68, 0.28), pt(0.56, 0.34), pt(0.42, 0.24)]
        dr.polygon(idx_f, fill=glove)
        for fy in (0.44, 0.56, 0.68):
            f_poly = [pt(0.44, fy), pt(0.68, fy - 0.08), pt(0.75, fy + 0.02), pt(0.50, fy + 0.10)]
            dr.polygon(f_poly, fill=glove if fy < 0.6 else glove_sh)
            for i in range(len(f_poly)):
                dr.line([f_poly[i], f_poly[(i + 1) % len(f_poly)]], fill=ink, width=max(3, int(6 * scale)))
        for i in range(len(idx_f)):
            dr.line([idx_f[i], idx_f[(i + 1) % len(idx_f)]], fill=ink, width=max(3, int(6 * scale)))

        paste_rgba_pil(canvas, im, x0, y0)
        draw_paint_drip(canvas, can_cx + 12 * scale, can_cy + 102 * scale, 42 * scale, 2.8 * scale, (242, 62, 128), rng)


def draw_korean_tiger(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    scale: float,
    rng: np.random.Generator,
    part: str = "full",
) -> None:
    """
    Fierce-friendly Minhwa/street-art Korean Tiger head peeking between '강남' and 'ANDONG',
    with curved organic fur silhouette and playful clawed paws gripping the top of 'ANDONG'!
    """
    if part in ("head", "full"):
        draw_spray_cloud(canvas, cx, cy, 205 * scale, 175 * scale, (255, 118, 36), 0.38, rng, 10)
        draw_spray_cloud(canvas, cx + 25 * scale, cy - 25 * scale, 155 * scale, 125 * scale, (255, 224, 52), 0.28, rng, -12)

        w_box = int(420 * scale)
        h_box = int(380 * scale)
        x0 = int(cx - w_box * 0.5)
        y0 = int(cy - h_box * 0.5)
        im = Image.new("RGBA", (w_box, h_box), (0, 0, 0, 0))
        dr = ImageDraw.Draw(im)

        def pt(nx: float, ny: float) -> tuple[float, float]:
            return (nx * w_box, ny * h_box)

        ink = (18, 16, 24, 255)
        fur_hi = (255, 178, 42, 255)
        fur_mid = (242, 114, 30, 255)
        fur_deep = (196, 62, 26, 255)
        cream = (252, 246, 232, 255)
        rim_lime = (158, 252, 68, 238)
        eye_em = (74, 248, 156, 255)

        def outline_poly(pts: list[tuple[float, float]], fill: tuple[int, int, int, int], ow: int = 8) -> None:
            dr.polygon(pts, fill=fill)
            for i in range(len(pts)):
                dr.line([pts[i], pts[(i + 1) % len(pts)]], fill=ink, width=max(3, int(ow * scale)))

        # Rounded organic tiger ears
        ear_l = sample_closed_catmull_rom([pt(0.16, 0.32), pt(0.11, 0.14), pt(0.26, 0.09), pt(0.37, 0.22)], 6)
        ear_r = sample_closed_catmull_rom([pt(0.63, 0.22), pt(0.74, 0.09), pt(0.89, 0.14), pt(0.84, 0.32)], 6)
        dr.polygon([(p[0] - 6 * scale, p[1] - 6 * scale) for p in ear_l], fill=rim_lime)
        dr.polygon([(p[0] + 6 * scale, p[1] - 6 * scale) for p in ear_r], fill=rim_lime)
        outline_poly(ear_l, fur_mid, ow=8)
        outline_poly(ear_r, fur_mid, ow=8)
        dr.polygon([pt(0.18, 0.26), pt(0.17, 0.16), pt(0.28, 0.17)], fill=(248, 162, 146, 255))
        dr.polygon([pt(0.82, 0.26), pt(0.83, 0.16), pt(0.72, 0.17)], fill=(248, 162, 146, 255))

        head_poly = [
            pt(0.30, 0.18),
            pt(0.50, 0.13),
            pt(0.70, 0.18),
            pt(0.85, 0.33),
            pt(0.95, 0.51),
            pt(0.86, 0.62),
            pt(0.92, 0.70),
            pt(0.76, 0.80),
            pt(0.60, 0.90),
            pt(0.40, 0.90),
            pt(0.24, 0.80),
            pt(0.08, 0.70),
            pt(0.14, 0.62),
            pt(0.05, 0.51),
            pt(0.15, 0.33),
        ]
        dr.polygon([(p[0] - 8 * scale, p[1] - 6 * scale) for p in head_poly], fill=rim_lime)
        dr.polygon([(p[0] + 10 * scale, p[1] + 12 * scale) for p in head_poly], fill=(22, 18, 38, 225))
        dr.polygon(head_poly, fill=fur_mid)

        dr.ellipse((0.23 * w_box, 0.17 * h_box, 0.77 * w_box, 0.56 * h_box), fill=fur_hi)
        dr.polygon([pt(0.72, 0.26), pt(0.93, 0.51), pt(0.76, 0.78), pt(0.62, 0.56)], fill=fur_deep)

        ruff_l = [pt(0.15, 0.54), pt(0.06, 0.53), pt(0.15, 0.62), pt(0.09, 0.70), pt(0.26, 0.78), pt(0.38, 0.66)]
        ruff_r = [pt(0.85, 0.54), pt(0.94, 0.53), pt(0.85, 0.62), pt(0.91, 0.70), pt(0.74, 0.78), pt(0.62, 0.66)]
        dr.polygon(ruff_l, fill=cream)
        dr.polygon(ruff_r, fill=cream)
        dr.ellipse((0.28 * w_box, 0.55 * h_box, 0.54 * w_box, 0.76 * h_box), fill=cream, outline=ink, width=max(3, int(6 * scale)))
        dr.ellipse((0.46 * w_box, 0.55 * h_box, 0.72 * w_box, 0.76 * h_box), fill=cream, outline=ink, width=max(3, int(6 * scale)))

        stripes = [
            [pt(0.36, 0.20), pt(0.64, 0.20), pt(0.61, 0.25), pt(0.39, 0.25)],
            [pt(0.40, 0.28), pt(0.60, 0.28), pt(0.58, 0.33), pt(0.42, 0.33)],
            [pt(0.47, 0.19), pt(0.53, 0.19), pt(0.52, 0.36), pt(0.48, 0.36)],
            [pt(0.12, 0.38), pt(0.30, 0.40), pt(0.26, 0.46), pt(0.10, 0.44)],
            [pt(0.08, 0.49), pt(0.27, 0.50), pt(0.24, 0.55), pt(0.07, 0.53)],
            [pt(0.88, 0.38), pt(0.70, 0.40), pt(0.74, 0.46), pt(0.90, 0.44)],
            [pt(0.92, 0.49), pt(0.73, 0.50), pt(0.76, 0.55), pt(0.93, 0.53)],
        ]
        for stp in stripes:
            dr.polygon(stp, fill=ink)

        for eye_outer, eye_in, pupil in [
            ([pt(0.24, 0.44), pt(0.38, 0.38), pt(0.45, 0.48), pt(0.32, 0.52)], (0.31, 0.41, 0.42, 0.50), (0.36, 0.45)),
            ([pt(0.76, 0.44), pt(0.62, 0.38), pt(0.55, 0.48), pt(0.68, 0.52)], (0.58, 0.41, 0.69, 0.50), (0.64, 0.45)),
        ]:
            outline_poly(eye_outer, (255, 242, 118, 255), ow=6)
            dr.ellipse(
                (eye_in[0] * w_box, eye_in[1] * h_box, eye_in[2] * w_box, eye_in[3] * h_box),
                fill=eye_em,
                outline=ink,
                width=max(2, int(4 * scale)),
            )
            px, py = pt(*pupil)
            dr.ellipse((px - 8 * scale, py - 9 * scale, px + 8 * scale, py + 9 * scale), fill=ink)
            dr.ellipse((px - 5 * scale, py - 7 * scale, px + 1 * scale, py - 1 * scale), fill=(255, 255, 255, 255))

        dr.line([pt(0.22, 0.36), pt(0.44, 0.40)], fill=ink, width=max(5, int(10 * scale)))
        dr.line([pt(0.78, 0.36), pt(0.56, 0.40)], fill=ink, width=max(5, int(10 * scale)))

        nose = [pt(0.42, 0.54), pt(0.58, 0.54), pt(0.50, 0.64)]
        outline_poly(nose, (238, 86, 108, 255), ow=5)
        mouth = [pt(0.32, 0.72), pt(0.50, 0.69), pt(0.68, 0.72), pt(0.62, 0.86), pt(0.50, 0.89), pt(0.38, 0.86)]
        outline_poly(mouth, (158, 28, 52, 255), ow=6)
        outline_poly([pt(0.36, 0.71), pt(0.43, 0.71), pt(0.39, 0.81)], cream, ow=4)
        outline_poly([pt(0.57, 0.71), pt(0.64, 0.71), pt(0.61, 0.81)], cream, ow=4)
        dr.ellipse((0.43 * w_box, 0.79 * h_box, 0.57 * w_box, 0.88 * h_box), fill=(248, 118, 134, 255))

        for i in range(len(head_poly)):
            dr.line([head_poly[i], head_poly[(i + 1) % len(head_poly)]], fill=ink, width=max(5, int(9 * scale)))

        for w_pts in [
            [pt(0.30, 0.64), pt(0.14, 0.61), pt(0.02, 0.64)],
            [pt(0.30, 0.69), pt(0.14, 0.71), pt(0.03, 0.77)],
            [pt(0.70, 0.64), pt(0.86, 0.61), pt(0.98, 0.64)],
            [pt(0.70, 0.69), pt(0.86, 0.71), pt(0.97, 0.77)],
        ]:
            dr.line(sample_catmull_rom(w_pts, 8), fill=ink, width=max(4, int(8 * scale)))
            dr.line(sample_catmull_rom(w_pts, 8), fill=(255, 255, 255, 245), width=max(2, int(4 * scale)))

        paste_rgba_pil(canvas, im, x0, y0)

    if part in ("paws", "full"):
        # Two playful striped tiger paws gripping OVER the top bar of 'ANDONG' so the tiger is grown into the piece!
        for side, px_off, py_off in [(-1, -108 * scale, 148 * scale), (1, 112 * scale, 132 * scale)]:
            pw_b, ph_b = int(120 * scale), int(95 * scale)
            x0 = int(cx + px_off - pw_b * 0.5)
            y0 = int(cy + py_off - ph_b * 0.5)
            im = Image.new("RGBA", (pw_b, ph_b), (0, 0, 0, 0))
            dr = ImageDraw.Draw(im)
            ink = (18, 16, 24, 255)
            # Three chunky gripping toes + claws
            for toe_i, tx_rel in enumerate([0.24, 0.50, 0.76]):
                tx = tx_rel * pw_b
                ty = (0.48 + (0.04 if toe_i == 1 else 0.0)) * ph_b
                rx, ry = 0.19 * pw_b, 0.34 * ph_b
                dr.ellipse((tx - rx, ty - ry, tx + rx, ty + ry), fill=(246, 134, 34, 255), outline=ink, width=max(3, int(6 * scale)))
                # White toe tip + tiny playful claw
                dr.ellipse((tx - rx * 0.58, ty + ry * 0.12, tx + rx * 0.58, ty + ry * 0.85), fill=(252, 246, 232, 255))
                dr.polygon(
                    [(tx - 5 * scale, ty + ry * 0.72), (tx + 5 * scale, ty + ry * 0.72), (tx, ty + ry * 1.15)],
                    fill=(252, 246, 232, 255),
                    outline=ink,
                )
            paste_rgba_pil(canvas, im, x0, y0)


# ---------------------------------------------------------------------------
# Street-Level Handstyle Tags (Pure Calligraphic Fat-Cap Strokes, NO Fonts!)
# ---------------------------------------------------------------------------
def _handstyle_strokes(ch: str) -> list[list[tuple[float, float]]]:
    table: dict[str, list[list[tuple[float, float]]]] = {
        "J": [[(0.25, 0.12), (0.85, 0.06)], [(0.65, 0.10), (0.60, 0.65), (0.38, 0.94), (0.08, 0.78)]],
        "H": [[(0.18, 0.08), (0.12, 0.94)], [(0.84, 0.06), (0.76, 0.94)], [(0.14, 0.52), (0.82, 0.44)]],
        "8": [[(0.52, 0.08), (0.18, 0.25), (0.82, 0.70), (0.48, 0.94), (0.16, 0.74), (0.82, 0.28), (0.52, 0.08)]],
        "4": [[(0.68, 0.08), (0.12, 0.62), (0.90, 0.56)], [(0.68, 0.08), (0.62, 0.94)]],
        "N": [[(0.14, 0.92), (0.18, 0.10), (0.78, 0.90), (0.84, 0.08)]],
        "D": [[(0.16, 0.08), (0.14, 0.92)], [(0.16, 0.10), (0.82, 0.22), (0.86, 0.62), (0.14, 0.92)]],
        "K": [[(0.16, 0.08), (0.14, 0.92)], [(0.84, 0.10), (0.20, 0.52), (0.88, 0.92)]],
        "G": [[(0.84, 0.20), (0.45, 0.06), (0.14, 0.34), (0.20, 0.84), (0.78, 0.86), (0.84, 0.52), (0.50, 0.52)]],
        "1": [[(0.28, 0.26), (0.56, 0.08), (0.50, 0.92)], [(0.22, 0.92), (0.82, 0.88)]],
        "5": [[(0.82, 0.10), (0.22, 0.12), (0.18, 0.46), (0.78, 0.48), (0.84, 0.78), (0.46, 0.94), (0.14, 0.82)]],
        "봄": [
            [(0.20, 0.08), (0.18, 0.44), (0.80, 0.42), (0.82, 0.08)],
            [(0.18, 0.26), (0.80, 0.24)],
            [(0.50, 0.44), (0.50, 0.60)],
            [(0.06, 0.60), (0.94, 0.57)],
            [(0.20, 0.72), (0.80, 0.70), (0.82, 0.94), (0.20, 0.94), (0.20, 0.72)],
        ],
        "월": [
            [(0.32, 0.10), (0.14, 0.24), (0.34, 0.38), (0.54, 0.22), (0.32, 0.10)],
            [(0.08, 0.48), (0.62, 0.44)],
            [(0.34, 0.46), (0.32, 0.66)],
            [(0.80, 0.06), (0.78, 0.64)],
            [(0.18, 0.72), (0.82, 0.70), (0.82, 0.82), (0.20, 0.82), (0.20, 0.94), (0.86, 0.92)],
        ],
        "안": [
            [(0.34, 0.14), (0.12, 0.34), (0.36, 0.54), (0.54, 0.32), (0.34, 0.14)],
            [(0.76, 0.06), (0.74, 0.64)],
            [(0.74, 0.34), (0.98, 0.30)],
            [(0.20, 0.64), (0.18, 0.92), (0.90, 0.88)],
        ],
        "동": [
            [(0.82, 0.10), (0.18, 0.12), (0.16, 0.44), (0.84, 0.42)],
            [(0.50, 0.44), (0.50, 0.62)],
            [(0.06, 0.62), (0.94, 0.59)],
            [(0.50, 0.72), (0.22, 0.84), (0.52, 0.96), (0.78, 0.83), (0.50, 0.72)],
        ],
        "크": [
            [(0.12, 0.14), (0.84, 0.10), (0.76, 0.64)],
            [(0.18, 0.40), (0.78, 0.36)],
            [(0.06, 0.84), (0.94, 0.80)],
        ],
        "루": [
            [(0.16, 0.10), (0.84, 0.08), (0.82, 0.28), (0.18, 0.30), (0.18, 0.50), (0.86, 0.48)],
            [(0.06, 0.68), (0.94, 0.65)],
            [(0.50, 0.67), (0.48, 0.94)],
        ],
        "낙": [
            [(0.18, 0.10), (0.16, 0.46), (0.58, 0.42)],
            [(0.78, 0.06), (0.76, 0.56)],
            [(0.76, 0.30), (0.98, 0.26)],
            [(0.20, 0.68), (0.82, 0.65), (0.78, 0.94)],
        ],
    }
    return table.get(ch, [[(0.2, 0.2), (0.8, 0.8)]])


def draw_handstyle_tag(
    canvas: np.ndarray,
    text: str,
    x: float,
    y: float,
    char_w: float,
    char_h: float,
    color: tuple[int, int, int],
    rng: np.random.Generator,
    angle_deg: float = -6.0,
    stroke_w: float = 6.2,
    outline_col: tuple[int, int, int] | None = (14, 16, 22),
    add_underline: bool = True,
    add_halo: bool = False,
) -> None:
    step = char_w * 0.84
    total_w = char_w + (len(text) - 1) * step
    pad = int(max(char_w, char_h) * 0.9) + 32
    x0 = max(0, int(x - total_w * 0.5 - pad))
    y0 = max(0, int(y - char_h * 0.6 - pad))
    x1 = min(canvas.shape[1], int(x + total_w * 0.5 + pad))
    y1 = min(canvas.shape[0], int(y + char_h * 0.8 + pad))
    if x1 <= x0 or y1 <= y0:
        return

    mask = Image.new("L", (x1 - x0, y1 - y0), 0)
    dr = ImageDraw.Draw(mask)
    ang = math.radians(angle_deg)
    ca, sa = math.cos(ang), math.sin(ang)

    def to_buf(lx: float, ly: float) -> tuple[float, float]:
        rx = lx * ca - ly * sa
        ry = lx * sa + ly * ca
        return (x + rx - x0, y + ry - y0)

    def paint_stroke(pts_buf: list[tuple[float, float]], w_px: float) -> None:
        curve = sample_catmull_rom(pts_buf, samples_per_seg=10)
        for i, (px, py) in enumerate(curve):
            t = i / max(1, len(curve) - 1)
            r = w_px * 0.5 * (0.68 + 0.48 * math.sin(t * math.pi))
            dr.ellipse((px - r, py - r, px + r, py + r), fill=255)

    for idx, ch in enumerate(text):
        u0 = (idx - (len(text) - 1) * 0.5) * step
        jitter_y = float(rng.uniform(-char_h * 0.06, char_h * 0.06))
        for st in _handstyle_strokes(ch):
            pts_b = []
            for nx, ny in st:
                lx = u0 + (nx - 0.5) * char_w - (ny - 0.5) * char_h * 0.22
                ly = jitter_y + (ny - 0.5) * char_h
                pts_b.append(to_buf(lx, ly))
            paint_stroke(pts_b, stroke_w)

    if add_underline:
        ul = [
            to_buf(-total_w * 0.52, char_h * 0.58),
            to_buf(0.0, char_h * 0.50),
            to_buf(total_w * 0.56, char_h * 0.56),
            to_buf(total_w * 0.42, char_h * 0.72),
        ]
        paint_stroke(ul, stroke_w * 0.82)

    if add_halo:
        halo = [
            to_buf(-total_w * 0.18, -char_h * 0.62),
            to_buf(0.0, -char_h * 0.72),
            to_buf(total_w * 0.20, -char_h * 0.62),
            to_buf(0.0, -char_h * 0.52),
            to_buf(-total_w * 0.18, -char_h * 0.62),
        ]
        paint_stroke(halo, stroke_w * 0.7)

    m_arr = np.asarray(mask, dtype=np.uint8)
    if outline_col is not None:
        out_m = dilate_mask(m_arr, 3)
        alpha_composite_color(canvas, outline_col, (out_m.astype(np.float32) / 255.0) * 0.84, x0, y0)
    soft_m = blur_mask(m_arr, radius=0.6)
    alpha_composite_color(canvas, color, soft_m * 0.96, x0, y0)

    for _ in range(int(rng.integers(2, 5))):
        dx = x + float(rng.uniform(-total_w * 0.42, total_w * 0.42))
        dy = y + char_h * 0.36
        draw_paint_drip(canvas, dx, dy, float(rng.uniform(16, 52)), float(rng.uniform(1.6, 2.8)), color, rng, 0.86)


# ---------------------------------------------------------------------------
# Master Wall Choreography (Continuous 100m x 82m Urban Wildstyle Mural!)
# ---------------------------------------------------------------------------
def paint_wildstyle_wall(seed: int = 202605) -> Image.Image:
    rng = np.random.default_rng(seed)

    # ---- LAYER 0: Raw weathered concrete retaining wall ----
    canvas, concrete_grain = build_concrete_wall(rng)

    # ---- LAYER 1: Historical weathered roller fill-ins & old faded ghost pieces ----
    roller_patches = [
        (330, 320, 460, 290, (72, 118, 128), 0.36, -6.0),
        (560, 560, 420, 270, (148, 108, 92), 0.32, 7.0),
        (980, 480, 620, 380, (96, 82, 122), 0.34, -3.0),
        (1460, 360, 500, 310, (78, 122, 98), 0.32, 5.0),
        (1680, 670, 540, 300, (146, 116, 76), 0.30, -5.0),
        (240, 720, 360, 210, (112, 118, 104), 0.28, 4.0),
        (1140, 760, 480, 220, (86, 102, 116), 0.28, -4.0),
    ]
    for rx, ry, rw, rh, rcol, ralpha, rang in roller_patches:
        draw_roller_patch(canvas, rx, ry, rw, rh, rcol, ralpha, rng, angle_deg=rang)

    # Faded older ghost throw-ups peeking from underneath (painted years earlier!)
    render_graffiti_piece(
        canvas,
        "안동",
        cx=210,
        cy=525,
        letter_w=135,
        letter_h=145,
        style="bubble",
        fill_stops=[(0.0, (196, 188, 152)), (1.0, (158, 142, 118))],
        extrude_stops=[(0.0, (92, 88, 82)), (1.0, (72, 70, 68))],
        forcefield_col=(186, 198, 182),
        outline_col=(62, 60, 58),
        rng=rng,
        tilt_deg=-10.0,
        overlap=0.22,
        extrude_vec=(12.0, 14.0),
        outline_px=5,
        forcefield_px=7,
        aura_col=None,
        drips=4,
        fill_pattern="none",
        wild_arrows=False,
        alpha_mult=0.40,
    )
    render_graffiti_piece(
        canvas,
        "강남",
        cx=1230,
        cy=190,
        letter_w=125,
        letter_h=130,
        style="bubble",
        fill_stops=[(0.0, (154, 186, 178)), (1.0, (118, 146, 152))],
        extrude_stops=[(0.0, (74, 84, 92)), (1.0, (58, 66, 74))],
        forcefield_col=(172, 188, 184),
        outline_col=(56, 62, 68),
        rng=rng,
        tilt_deg=9.0,
        overlap=0.20,
        extrude_vec=(10.0, 12.0),
        outline_px=5,
        forcefield_px=7,
        aura_col=None,
        drips=3,
        fill_pattern="none",
        wild_arrows=False,
        alpha_mult=0.38,
    )
    render_graffiti_piece(
        canvas,
        "NDK",
        cx=1850,
        cy=445,
        letter_w=105,
        letter_h=125,
        style="bubble",
        fill_stops=[(0.0, (186, 158, 148)), (1.0, (148, 118, 122))],
        extrude_stops=[(0.0, (78, 66, 74)), (1.0, (58, 52, 60))],
        forcefield_col=(182, 168, 158),
        outline_col=(54, 48, 56),
        rng=rng,
        tilt_deg=-7.0,
        overlap=0.18,
        extrude_vec=(10.0, 12.0),
        outline_px=5,
        forcefield_px=7,
        aura_col=None,
        drips=3,
        fill_pattern="none",
        wild_arrows=False,
        alpha_mult=0.40,
    )

    # Atmospheric spray-paint clouds / overspray halos (leaving irregular exposed bare concrete pockets!)
    spray_clouds = [
        (430, 300, 340, 190, (24, 214, 232), 0.34, -9),
        (320, 610, 280, 170, (242, 68, 142), 0.32, 8),
        (1005, 495, 420, 260, (255, 86, 144), 0.34, -4),
        (980, 745, 360, 150, (82, 232, 118), 0.32, 3),
        (1600, 275, 340, 190, (124, 78, 242), 0.34, 7),
        (1665, 670, 370, 190, (255, 134, 42), 0.34, -6),
        (760, 370, 220, 150, (252, 224, 56), 0.26, 14),
        (1340, 560, 220, 160, (48, 234, 218), 0.28, -10),
    ]
    for scx, scy, srx, sry, scol, sa, sang in spray_clouds:
        draw_spray_cloud(canvas, scx, scy, srx, sry, scol, sa, rng, angle_deg=sang, speckle=0.35)

    # Sweeping fat-cap energy whips linking pieces seamlessly across x=1024!
    draw_fat_cap_whip(
        canvas,
        [(110, 460), (490, 390), (860, 470), (1220, 380), (1640, 475), (1960, 385)],
        18,
        10,
        (255, 242, 88),
        0.52,
        rng,
        glow_color=(255, 128, 42),
    )
    draw_fat_cap_whip(
        canvas,
        [(180, 780), (620, 660), (1040, 695), (1440, 595), (1920, 740)],
        14,
        8,
        (68, 246, 236),
        0.48,
        rng,
        glow_color=(42, 134, 246),
    )

    # ---- LAYER 2A: Upper-Left Crane Back-Wing (behind 정하동) ----
    draw_korean_crane(canvas, cx=665, cy=148, scale=0.88, rng=rng, part="back")

    # ---- LAYER 2B: Monumental Wildstyle '정하동' (Upper-Left, ~24m tall!) ----
    render_graffiti_piece(
        canvas,
        "정하동",
        cx=420,
        cy=300,
        letter_w=230,
        letter_h=260,
        style="wild",
        fill_stops=[
            (0.0, (52, 244, 255)),
            (0.45, (42, 224, 198)),
            (0.82, (166, 250, 72)),
            (1.0, (242, 255, 108)),
        ],
        extrude_stops=[
            (0.0, (34, 38, 108)),
            (0.6, (22, 24, 72)),
            (1.0, (14, 14, 42)),
        ],
        forcefield_col=(255, 62, 152),
        outline_col=(14, 16, 26),
        rng=rng,
        tilt_deg=-6.5,
        overlap=0.15,
        extrude_vec=(26.0, 28.0),
        outline_px=9,
        forcefield_px=15,
        aura_col=(36, 198, 255),
        drips=18,
        fill_pattern="wave",
        wild_arrows=True,
    )

    # Crane front-wing & head soaring OVER the upper wildstyle arrows of '정하동'!
    draw_korean_crane(canvas, cx=665, cy=148, scale=0.88, rng=rng, part="front")

    # ---- LAYER 2C: Juicy Bubble-Wildstyle '하회' (Mid-Left, overlapping 정하동 bottom!) ----
    render_graffiti_piece(
        canvas,
        "하회",
        cx=300,
        cy=605,
        letter_w=215,
        letter_h=225,
        style="bubble",
        fill_stops=[
            (0.0, (255, 226, 68)),
            (0.48, (255, 114, 72)),
            (1.0, (238, 42, 134)),
        ],
        extrude_stops=[
            (0.0, (86, 22, 74)),
            (1.0, (36, 12, 46)),
        ],
        forcefield_col=(62, 248, 232),
        outline_col=(16, 14, 24),
        rng=rng,
        tilt_deg=7.5,
        overlap=0.16,
        extrude_vec=(22.0, 24.0),
        outline_px=9,
        forcefield_px=14,
        aura_col=(255, 88, 122),
        drips=14,
        fill_pattern="bubbles",
        wild_arrows=False,
    )

    # ---- LAYER 2D: Upper-Right Giant Wildstyle '강남' ----
    render_graffiti_piece(
        canvas,
        "강남",
        cx=1640,
        cy=258,
        letter_w=235,
        letter_h=252,
        style="wild",
        fill_stops=[
            (0.0, (176, 112, 255)),
            (0.42, (74, 136, 255)),
            (0.84, (46, 226, 255)),
            (1.0, (192, 255, 255)),
        ],
        extrude_stops=[
            (0.0, (44, 20, 96)),
            (0.6, (26, 16, 62)),
            (1.0, (14, 12, 36)),
        ],
        forcefield_col=(244, 252, 68),
        outline_col=(14, 16, 26),
        rng=rng,
        tilt_deg=6.0,
        overlap=0.15,
        extrude_vec=(24.0, 26.0),
        outline_px=9,
        forcefield_px=15,
        aura_col=(136, 84, 255),
        drips=16,
        fill_pattern="shards",
        wild_arrows=True,
    )

    # ---- LAYER 2E: Hahoe Mask emerging proudly BEHIND/ABOVE '안동' (full grinning face visible!) ----
    draw_hahoe_mask_and_can(canvas, cx=1025, cy=232, scale=0.86, rng=rng, part="mask")

    # ---- LAYER 2F: CENTERPIECE Monumental Wildstyle '안동' (STRADDLING x=1024 SEAM!) ----
    render_graffiti_piece(
        canvas,
        "안동",
        cx=1008,
        cy=502,
        letter_w=272,
        letter_h=290,
        style="wild",
        fill_stops=[
            (0.0, (255, 64, 162)),
            (0.38, (255, 112, 58)),
            (0.76, (255, 212, 48)),
            (1.0, (255, 252, 168)),
        ],
        extrude_stops=[
            (0.0, (36, 24, 92)),
            (0.55, (20, 28, 68)),
            (1.0, (12, 16, 38)),
        ],
        forcefield_col=(92, 255, 198),
        outline_col=(14, 14, 22),
        rng=rng,
        tilt_deg=-4.0,
        overlap=0.14,
        extrude_vec=(28.0, 30.0),
        outline_px=10,
        forcefield_px=16,
        aura_col=(255, 72, 148),
        drips=20,
        fill_pattern="wave",
        wild_arrows=True,
    )

    # Hahoe Mask's foreground spray-can hand framing right side of '안동' & blasting neon mist!
    draw_hahoe_mask_and_can(canvas, cx=1025, cy=232, scale=0.86, rng=rng, part="can")

    # ---- LAYER 2G: Korean Tiger head peeking directly between '강남' and 'ANDONG'! ----
    draw_korean_tiger(canvas, cx=1470, cy=468, scale=0.84, rng=rng, part="head")

    # ---- LAYER 2H: Right-Side Heavy Sharp Wildstyle 'ANDONG' ----
    render_graffiti_piece(
        canvas,
        "ANDONG",
        cx=1670,
        cy=678,
        letter_w=146,
        letter_h=205,
        style="wild",
        fill_stops=[
            (0.0, (255, 236, 62)),
            (0.45, (255, 128, 36)),
            (0.85, (232, 42, 66)),
            (1.0, (186, 24, 78)),
        ],
        extrude_stops=[
            (0.0, (26, 46, 86)),
            (1.0, (14, 18, 42)),
        ],
        forcefield_col=(52, 242, 255),
        outline_col=(14, 14, 22),
        rng=rng,
        tilt_deg=-5.5,
        overlap=0.20,
        extrude_vec=(22.0, 24.0),
        outline_px=8,
        forcefield_px=13,
        aura_col=(255, 92, 42),
        drips=16,
        fill_pattern="shards",
        wild_arrows=True,
    )

    # Tiger's playful clawed paws gripping OVER the top of 'ANDONG'!
    draw_korean_tiger(canvas, cx=1470, cy=468, scale=0.84, rng=rng, part="paws")

    # ---- LAYER 2I: Lower-Center Heavy Wildstyle 'JEONGHA' (also straddling x=1024!) ----
    render_graffiti_piece(
        canvas,
        "JEONGHA",
        cx=865,
        cy=758,
        letter_w=128,
        letter_h=178,
        style="wild",
        fill_stops=[
            (0.0, (228, 255, 76)),
            (0.45, (64, 236, 118)),
            (1.0, (26, 184, 178)),
        ],
        extrude_stops=[
            (0.0, (24, 58, 72)),
            (1.0, (12, 24, 38)),
        ],
        forcefield_col=(255, 96, 168),
        outline_col=(14, 16, 24),
        rng=rng,
        tilt_deg=3.5,
        overlap=0.21,
        extrude_vec=(18.0, 20.0),
        outline_px=8,
        forcefield_px=12,
        aura_col=(72, 242, 134),
        drips=16,
        fill_pattern="bubbles",
        wild_arrows=True,
    )

    # ---- LAYER 3: Graffiti Accents (Stars, Sparks, Energy Whips) ----
    star_specs = [
        (165, 195, 34, 14, (255, 242, 72), (16, 16, 26), 14),
        (765, 355, 28, 12, (62, 248, 232), (16, 16, 26), -18),
        (1275, 245, 32, 13, (255, 86, 168), (16, 16, 26), 22),
        (1920, 415, 30, 13, (176, 255, 72), (16, 16, 26), -12),
        (510, 745, 26, 11, (255, 188, 52), (16, 16, 26), 8),
        (1285, 735, 26, 11, (72, 242, 255), (16, 16, 26), -24),
        (1900, 160, 28, 12, (255, 236, 76), (16, 16, 26), 18),
    ]
    for sx, sy, ro, ri, fc, oc, sang in star_specs:
        draw_graffiti_star(canvas, sx, sy, ro, ri, fc, oc, points=5, angle_deg=sang)

    draw_fat_cap_whip(canvas, [(120, 350), (260, 420), (410, 445)], 11, 3, (255, 255, 255), 0.78, rng, (255, 68, 162))
    draw_fat_cap_whip(canvas, [(1180, 365), (1320, 325), (1460, 345)], 12, 3, (255, 255, 255), 0.78, rng, (64, 242, 236))
    draw_fat_cap_whip(canvas, [(1720, 515), (1865, 535), (1995, 490)], 11, 3, (255, 242, 76), 0.80, rng, (255, 96, 48))

    # ---- LAYER 4: Lower Eye-Level Zone (0..12m, y = 868..1024) ----
    # Organic staggered & overlapping quick 2-color bubble throw-ups (NO uniform horizontal row!)
    # First: older partially covered street throw-ups underneath
    old_street_throws = [
        ("안동", 430, 955, 86, 92, [(0.0, (220, 224, 228)), (1.0, (164, 172, 182))], (148, 232, 224), 5.0),
        ("JH", 1095, 960, 80, 88, [(0.0, (238, 222, 164)), (1.0, (198, 162, 114))], (232, 116, 146), -8.0),
        ("낙동", 1605, 952, 84, 90, [(0.0, (186, 226, 198)), (1.0, (132, 178, 158))], (242, 236, 128), 6.0),
    ]
    for word, tx, ty, lw, lh, fstops, ffcol, ttilt in old_street_throws:
        render_graffiti_piece(
            canvas,
            word,
            cx=tx,
            cy=ty,
            letter_w=lw,
            letter_h=lh,
            style="bubble",
            fill_stops=fstops,
            extrude_stops=[(0.0, (32, 34, 42)), (1.0, (18, 20, 26))],
            forcefield_col=ffcol,
            outline_col=(18, 18, 24),
            rng=rng,
            tilt_deg=ttilt,
            overlap=0.18,
            extrude_vec=(7.0, 8.0),
            outline_px=4,
            forcefield_px=4,
            aura_col=None,
            drips=5,
            fill_pattern="none",
            wild_arrows=False,
            alpha_mult=0.68,
        )

    # Fresh overlapping street throw-ups staggered vertically & varying scales
    street_throwups = [
        ("JH", 120, 948, 76, 92, [(0.0, (242, 246, 252)), (1.0, (176, 188, 198))], (255, 76, 148), -8.0),
        ("낙동", 310, 916, 82, 90, [(0.0, (255, 238, 72)), (1.0, (255, 148, 46))], (46, 224, 238), 7.0),
        ("NDK", 560, 950, 70, 86, [(0.0, (148, 255, 78)), (1.0, (46, 204, 128))], (255, 255, 255), -5.0),
        ("봄", 755, 922, 92, 96, [(0.0, (255, 122, 182)), (1.0, (236, 52, 114))], (255, 236, 76), 9.0),
        ("G1G", 975, 954, 72, 86, [(0.0, (78, 238, 255)), (1.0, (56, 142, 248))], (255, 255, 255), -6.0),
        ("안동", 1235, 920, 86, 92, [(0.0, (244, 248, 255)), (1.0, (186, 196, 212))], (255, 112, 48), 5.0),
        ("하회", 1475, 952, 84, 90, [(0.0, (255, 186, 62)), (1.0, (242, 92, 54))], (92, 252, 198), -7.0),
        ("강남", 1735, 922, 86, 92, [(0.0, (192, 132, 255)), (1.0, (112, 76, 238))], (248, 255, 82), 6.0),
        ("JH84", 1938, 954, 56, 78, [(0.0, (112, 255, 168)), (1.0, (48, 212, 198))], (255, 88, 156), -5.0),
    ]
    for word, tx, ty, lw, lh, fstops, ffcol, ttilt in street_throwups:
        render_graffiti_piece(
            canvas,
            word,
            cx=tx,
            cy=ty,
            letter_w=lw,
            letter_h=lh,
            style="bubble",
            fill_stops=fstops,
            extrude_stops=[(0.0, (28, 30, 42)), (1.0, (16, 18, 26))],
            forcefield_col=ffcol,
            outline_col=(14, 16, 22),
            rng=rng,
            tilt_deg=ttilt,
            overlap=0.17,
            extrude_vec=(8.0, 9.0),
            outline_px=4,
            forcefield_px=5,
            aura_col=None,
            drips=7,
            fill_pattern="none",
            wild_arrows=False,
            alpha_mult=0.94,
        )

    # Bold fat-cap handstyle tags weaving over throw-ups & bare concrete gaps!
    handstyle_tags = [
        ("JH84", 212, 976, 40, 56, (255, 252, 240), -9.0, 6.4, True, True),
        ("안동크루", 442, 900, 38, 54, (255, 76, 152), 5.0, 6.0, True, False),
        ("NDK", 660, 972, 42, 56, (255, 238, 68), -8.0, 6.6, True, True),
        ("봄5월", 872, 908, 40, 54, (74, 248, 236), 6.0, 6.2, True, False),
        ("G1G", 1110, 974, 42, 56, (162, 255, 74), -7.0, 6.5, True, True),
        ("낙동", 1360, 906, 42, 56, (255, 134, 52), 7.0, 6.4, True, False),
        ("안동크루", 1605, 974, 38, 54, (255, 252, 242), -6.0, 6.0, True, False),
        ("JH84", 1842, 906, 38, 52, (255, 236, 72), 8.0, 6.2, True, True),
        ("봄5월", 82, 868, 34, 48, (242, 246, 252), -11.0, 5.4, True, False),
        ("NDK", 1978, 868, 34, 48, (72, 246, 232), 10.0, 5.4, True, False),
        ("G1G", 618, 864, 34, 46, (255, 92, 168), -5.0, 5.2, False, True),
        ("낙동", 1142, 868, 36, 48, (255, 242, 82), 4.0, 5.4, True, False),
    ]
    for tag, tx, ty, cw, ch, col, tang, sw, ul, hl in handstyle_tags:
        draw_handstyle_tag(
            canvas,
            tag,
            tx,
            ty,
            cw,
            ch,
            col,
            rng,
            angle_deg=tang,
            stroke_w=sw,
            outline_col=(14, 16, 22),
            add_underline=ul,
            add_halo=hl,
        )

    for _ in range(18):
        sx = float(rng.uniform(40, W - 40))
        sy = float(rng.uniform(865, 1005))
        scol = rng.choice([(255, 255, 255), (255, 232, 68), (56, 242, 232), (255, 76, 152), (148, 255, 74)])
        draw_spray_splatter(canvas, sx, sy, float(rng.uniform(22, 58)), tuple(int(c) for c in scol), int(rng.integers(14, 34)), rng, 0.72)

    # ---- LAYER 5: Matte Concrete Texture Bleed-Through & Subtle Footing Weathering ----
    canvas = canvas * (1.0 + concrete_grain[:, :, None] * 0.14)
    yy_foot = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    foot_grime = np.clip((yy_foot - 0.965) / 0.035, 0.0, 1.0)
    canvas = canvas * (1.0 - 0.24 * foot_grime[:, :, None]) + 52.0 * (0.24 * foot_grime[:, :, None])

    return Image.fromarray(np.clip(canvas, 0.0, 255.0).astype(np.uint8), mode="RGB")


# ---------------------------------------------------------------------------
# 90-Color Quantization + RLE Compression + Luau Emitter
# ---------------------------------------------------------------------------
def encode_rle(indices: np.ndarray) -> str:
    flat = indices.reshape(-1)
    n = len(flat)
    if n == 0:
        return ""
    changes = np.nonzero(flat[1:] != flat[:-1])[0] + 1
    starts = np.concatenate(([0], changes))
    ends = np.concatenate((changes, [n]))
    out_chars: list[str] = []
    alpha = ALPHA
    for s, e in zip(starts.tolist(), ends.tolist()):
        c_idx = int(flat[s])
        run = e - s
        c_ch = alpha[c_idx]
        while run > 90:
            out_chars.append(c_ch)
            out_chars.append(alpha[89])
            run -= 90
        out_chars.append(c_ch)
        out_chars.append(alpha[run - 1])
    return "".join(out_chars)


def decode_rle(rle: str, width: int, height: int, palette: list[int]) -> Image.Image:
    inv = {ch: i for i, ch in enumerate(ALPHA)}
    pixels = bytearray(width * height * 3)
    pos = 0
    assert len(rle) % 2 == 0, "RLE length must be even"
    for i in range(0, len(rle), 2):
        c_idx = inv[rle[i]]
        run_len = inv[rle[i + 1]] + 1
        r = palette[c_idx * 3]
        g = palette[c_idx * 3 + 1]
        b = palette[c_idx * 3 + 2]
        pixels[pos : pos + run_len * 3] = bytes((r, g, b)) * run_len
        pos += run_len * 3
    assert pos == width * height * 3, f"Decoded {pos} bytes, expected {width * height * 3}"
    return Image.frombytes("RGB", (width, height), bytes(pixels))


def quantize_strip_seamless(
    master_2048x1024: Image.Image,
    dither_mode: str = "none",
) -> tuple[list[int], np.ndarray, np.ndarray]:
    full_small = master_2048x1024.resize((TILE_W * 2, TILE_H), Image.Resampling.LANCZOS)
    if dither_mode == "floyd":
        dither = Image.Dither.FLOYDSTEINBERG
    elif dither_mode == "mild_blur_none":
        # Ultra-light Gaussian blur (0.55px) keeps crisp outlines & thin tags sharp while removing 1px concrete speckle
        full_small = full_small.filter(ImageFilter.GaussianBlur(radius=0.55))
        dither = Image.Dither.NONE
    elif dither_mode == "median_none":
        full_small = full_small.filter(ImageFilter.MedianFilter(size=3))
        dither = Image.Dither.NONE
    else:
        dither = Image.Dither.NONE

    q = full_small.quantize(colors=NUM_COLORS, method=Image.Quantize.MEDIANCUT, dither=dither)
    raw_pal = q.getpalette()[: NUM_COLORS * 3]
    if len(raw_pal) < NUM_COLORS * 3:
        raw_pal = list(raw_pal) + [0] * (NUM_COLORS * 3 - len(raw_pal))
    idx_full = np.asarray(q, dtype=np.uint8)
    return list(raw_pal), idx_full[:, :TILE_W].copy(), idx_full[:, TILE_W:].copy()


def chunk_even(s: str, max_len: int = CHUNK_LEN) -> list[str]:
    assert max_len % 2 == 0
    return [s[i : i + max_len] for i in range(0, len(s), max_len)]


def write_luau_module(
    out_path: Path,
    tiles: dict[str, tuple[int, int, list[int], list[str]]],
) -> None:
    lines: list[str] = [
        "--!strict",
        "export type StripTile = {",
        "\tid: string,",
        "\twidth: number,",
        "\theight: number,",
        "\tpalette: { number }, -- flat { r0, g0, b0, r1, g1, b1, ... } length = numColors * 3",
        "\trleChunks: { string },",
        "}",
        "",
        "local GraffitiStripData = {}",
        "GraffitiStripData.ALPHABET =",
        f'\t"{ALPHA}"',
        "GraffitiStripData.TILES = {",
    ]
    for tid, (tw, th, pal, chunks) in tiles.items():
        lines.append(f"\t{tid} = {{")
        lines.append(f'\t\tid = "{tid}",')
        lines.append(f"\t\twidth = {tw},")
        lines.append(f"\t\theight = {th},")
        lines.append("\t\tpalette = {")
        for v in pal:
            lines.append(f"\t\t\t{v},")
        lines.append("\t\t},")
        lines.append("\t\trleChunks = {")
        for ch in chunks:
            lines.append(f'\t\t\t"{ch}",')
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("} :: { [string]: StripTile }")
    lines.append("")
    lines.append("return GraffitiStripData")
    lines.append("")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def main() -> None:
    STRIPS_DIR.mkdir(parents=True, exist_ok=True)
    print("Painting 2048x1024 continuous urban wildstyle graffiti wall (v2 refined)...")
    master = paint_wildstyle_wall(seed=202605)

    p_master = STRIPS_DIR / "north_gangnam1_100m.png"
    master.save(p_master, optimize=True)
    print(f"Saved master: {p_master} ({master.size})")

    resized_for_split = master.resize((2048, 512), Image.Resampling.LANCZOS)
    half_L = resized_for_split.crop((0, 0, 1024, 512))
    half_R = resized_for_split.crop((1024, 0, 2048, 512))
    p_L = STRIPS_DIR / "north_gangnam1_L.png"
    p_R = STRIPS_DIR / "north_gangnam1_R.png"
    half_L.save(p_L, optimize=True)
    half_R.save(p_R, optimize=True)
    print(f"Saved halves: {p_L} ({half_L.size}), {p_R} ({half_R.size})")

    street_crop = master.crop((0, H - 180, W, H))
    p_crop = STRIPS_DIR / "north_gangnam1_street_crop.png"
    street_crop.save(p_crop, optimize=True)
    print(f"Saved street crop: {p_crop} ({street_crop.size})")

    # Try mild_blur_none first (preserves sharp outlines & street tags much better than median while compressing well!)
    chosen_mode = "mild_blur_none"
    pal, idx_L, idx_R = quantize_strip_seamless(master, dither_mode="mild_blur_none")
    rle_L = encode_rle(idx_L)
    rle_R = encode_rle(idx_R)
    print(
        f"RLE (mild_blur_none): L={len(rle_L):,} bytes ({len(rle_L)/1024:.1f} KB), "
        f"R={len(rle_R):,} bytes ({len(rle_R)/1024:.1f} KB)"
    )

    if max(len(rle_L), len(rle_R)) > 108_000:
        chosen_mode = "median_none"
        pal, idx_L, idx_R = quantize_strip_seamless(master, dither_mode="median_none")
        rle_L = encode_rle(idx_L)
        rle_R = encode_rle(idx_R)
        print(
            f"RLE (median_none): L={len(rle_L):,} bytes ({len(rle_L)/1024:.1f} KB), "
            f"R={len(rle_R):,} bytes ({len(rle_R)/1024:.1f} KB)"
        )

    print(f"Selected quantization mode: {chosen_mode}")

    dec_L = decode_rle(rle_L, TILE_W, TILE_H, pal)
    dec_R = decode_rle(rle_R, TILE_W, TILE_H, pal)
    preview = Image.new("RGB", (TILE_W * 2, TILE_H))
    preview.paste(dec_L, (0, 0))
    preview.paste(dec_R, (TILE_W, 0))
    p_prev = STRIPS_DIR / "north_gangnam1_decoded_preview.png"
    preview.save(p_prev, optimize=True)
    print(f"Saved RLE round-trip decoded preview: {p_prev} ({preview.size})")

    tiles = {
        "north_gangnam1_L": (TILE_W, TILE_H, pal, chunk_even(rle_L, CHUNK_LEN)),
        "north_gangnam1_R": (TILE_W, TILE_H, pal, chunk_even(rle_R, CHUNK_LEN)),
    }
    write_luau_module(LUAU_OUT, tiles)
    print(f"Wrote Luau module: {LUAU_OUT} ({LUAU_OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
