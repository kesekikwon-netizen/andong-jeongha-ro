"""
Headless Blender 5.2.6 LTS procedural Korean street tree, pine, hedge, and weed mesh generator (v2 refined).
Season: 2026-03 (early spring / late March, Jeongha-dong, Andong) — consistent with Kakao Road View date.

Run:
  "%LOCALAPPDATA%/Programs/Blender/blender.exe" -b --python assets/blender/nature/build_nature_meshes.py

Outputs (all in assets/blender/nature/):
  - textures/*.png          : procedural bark & alpha-cutout early-spring foliage RGBA textures (512x512)
  - glb/*.glb               : Roblox-ready glTF Binary meshes (Y-up, meter units, origin at (0,0,0), 1.8k-5.5k tris)
  - nature_assets.blend     : source Blender file containing all generated meshes
  - manifest.json           : triangle counts, dimensions (m), SHA-256 hashes of every GLB
  - renders/species_grid.png: single-pass daylight visual verification render
"""

import hashlib
import json
import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

OUT_DIR = Path(__file__).resolve().parent
TEX_DIR = OUT_DIR / "textures"
GLB_DIR = OUT_DIR / "glb"
RENDER_DIR = OUT_DIR / "renders"
TEX_DIR.mkdir(parents=True, exist_ok=True)
GLB_DIR.mkdir(parents=True, exist_ok=True)
RENDER_DIR.mkdir(parents=True, exist_ok=True)


# ---------------------------------------------------------------------------
# 1. Procedural Botanical Texture Generator
# ---------------------------------------------------------------------------

def _hash2(x: int, y: int, seed: int) -> float:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0x7FFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
    return (n & 0xFFFF) / 65535.0


def _value_noise(x: float, y: float, seed: int) -> float:
    ix, iy = int(math.floor(x)), int(math.floor(y))
    fx, fy = x - ix, y - iy
    u = fx * fx * (3.0 - 2.0 * fx)
    v = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2(ix, iy, seed)
    b = _hash2(ix + 1, iy, seed)
    c = _hash2(ix, iy + 1, seed)
    d = _hash2(ix + 1, iy + 1, seed)
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v


def _save_rgba_png(name: str, w: int, h: int, pixels: list[float]) -> Path:
    img = bpy.data.images.new(name=name, width=w, height=h, alpha=True, float_buffer=False)
    img.pixels.foreach_set(pixels)
    path = TEX_DIR / f"{name}.png"
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    return path


def make_bark_texture(
    name: str,
    base_rgb: tuple[float, float, float],
    ridge_rgb: tuple[float, float, float],
    seed: int,
    upper_rgb: tuple[float, float, float] | None = None,
    lenticels: bool = False,
    w: int = 256,
    h: int = 256,
) -> Path:
    pixels = [0.0] * (w * h * 4)
    for y in range(h):
        vy = y / h
        if upper_rgb is not None:
            t_up = max(0.0, min(1.0, (vy - 0.28) / 0.44))
            b0 = tuple(base_rgb[i] * (1 - t_up) + upper_rgb[i] * t_up for i in range(3))
            r0 = tuple(ridge_rgb[i] * (1 - t_up) + (upper_rgb[i] * 0.72) * t_up for i in range(3))
        else:
            b0, r0 = base_rgb, ridge_rgb
        for x in range(w):
            vx = x / w
            ang = vx * math.tau
            nx = math.cos(ang) * 4.5 + 10.0
            n1 = _value_noise(nx * 2.2, vy * 5.0, seed)
            n2 = _value_noise(nx * 6.0, vy * 18.0, seed + 17)
            furrow = max(0.0, min(1.0, n1 * 0.65 + n2 * 0.35))
            c = [b0[i] * furrow + r0[i] * (1.0 - furrow) for i in range(3)]
            if lenticels:
                ln = _value_noise(vx * 7.0, vy * 48.0, seed + 91)
                if ln > 0.78:
                    k = (ln - 0.78) / 0.22
                    c = [min(1.0, c[i] + 0.14 * k) for i in range(3)]
            idx = (y * w + x) * 4
            pixels[idx] = c[0]
            pixels[idx + 1] = c[1]
            pixels[idx + 2] = c[2]
            pixels[idx + 3] = 1.0
    return _save_rgba_png(name, w, h, pixels)


def _draw_disk(
    buf: list[float],
    w: int,
    h: int,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    angle: float,
    rgb: tuple[float, float, float],
    alpha: float = 1.0,
):
    ca, sa = math.cos(angle), math.sin(angle)
    rad = max(rx, ry) + 2.0
    x0 = max(0, int(cx - rad))
    x1 = min(w - 1, int(cx + rad))
    y0 = max(0, int(cy - rad))
    y1 = min(h - 1, int(cy + rad))
    for y in range(y0, y1 + 1):
        dy = y - cy
        for x in range(x0, x1 + 1):
            dx = x - cx
            lx = dx * ca + dy * sa
            ly = -dx * sa + dy * ca
            d2 = (lx / rx) ** 2 + (ly / ry) ** 2
            if d2 <= 1.0:
                shade = 0.86 + 0.24 * (1.0 - d2)
                idx = (y * w + x) * 4
                buf[idx] = min(1.0, rgb[0] * shade)
                buf[idx + 1] = min(1.0, rgb[1] * shade)
                buf[idx + 2] = min(1.0, rgb[2] * shade)
                buf[idx + 3] = max(buf[idx + 3], alpha)


def _draw_line(
    buf: list[float],
    w: int,
    h: int,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    thick: float,
    rgb: tuple[float, float, float],
):
    steps = max(4, int(math.hypot(x1 - x0, y1 - y0) * 1.4))
    for i in range(steps + 1):
        t = i / steps
        px = x0 + (x1 - x0) * t
        py = y0 + (y1 - y0) * t
        _draw_disk(buf, w, h, px, py, thick, thick, 0.0, rgb, 1.0)


def make_leaf_cluster_texture(
    name: str,
    kind: str,
    palette: list[tuple[float, float, float]],
    twig_rgb: tuple[float, float, float],
    seed: int,
    w: int = 256,
    h: int = 256,
) -> Path:
    rng = random.Random(seed)
    buf = [0.0] * (w * h * 4)

    if kind == "pine":
        # Lush radiating Pinus densiflora needle bursts with crisp sunlit needle silhouettes
        centers = [
            (w * 0.50, h * 0.52, 1.05),
            (w * 0.26, h * 0.58, 0.90),
            (w * 0.74, h * 0.56, 0.90),
            (w * 0.34, h * 0.32, 0.88),
            (w * 0.66, h * 0.33, 0.88),
            (w * 0.50, h * 0.76, 0.85),
            (w * 0.20, h * 0.38, 0.72),
            (w * 0.80, h * 0.40, 0.72),
            (w * 0.38, h * 0.72, 0.76),
            (w * 0.62, h * 0.72, 0.76),
        ]
        for cx, cy, _ in centers:
            _draw_line(buf, w, h, w * 0.5, h * 0.14, cx, cy, 2.3, twig_rgb)
        for cx, cy, sc in centers:
            for k in range(40):
                ang = (k / 40.0) * math.tau + rng.uniform(-0.10, 0.10)
                nlen = rng.uniform(24.0, 48.0) * sc
                col = palette[k % len(palette)]
                col = tuple(max(0.0, min(1.0, c + rng.uniform(-0.04, 0.05))) for c in col)
                _draw_line(
                    buf, w, h, cx, cy,
                    cx + math.cos(ang) * nlen, cy + math.sin(ang) * nlen,
                    1.85, col,
                )
    elif kind == "hedge":
        for _ in range(300):
            cx = rng.uniform(10, w - 10)
            cy = rng.uniform(10, h - 10)
            if math.hypot((cx - w * 0.5) / (w * 0.48), (cy - h * 0.5) / (h * 0.48)) > 1.03:
                continue
            col = rng.choice(palette)
            col = tuple(max(0.0, min(1.0, c + rng.uniform(-0.05, 0.05))) for c in col)
            _draw_disk(
                buf, w, h, cx, cy,
                rng.uniform(7.5, 13.5), rng.uniform(5.0, 9.0),
                rng.uniform(0, math.pi), col, 1.0,
            )
    elif kind == "weed":
        for k in range(52):
            bx = w * 0.5 + rng.uniform(-w * 0.30, w * 0.30)
            by = 4.0
            lean = rng.uniform(-0.55, 0.55) + (bx - w * 0.5) / (w * 0.65)
            bh = rng.uniform(h * 0.35, h * 0.92)
            mx = bx + lean * bh * 0.45
            my = by + bh * 0.55
            tx = bx + lean * bh * 1.05
            ty = by + bh
            col = palette[k % len(palette)]
            col = tuple(max(0.0, min(1.0, c + rng.uniform(-0.04, 0.04))) for c in col)
            _draw_line(buf, w, h, bx, by, mx, my, rng.uniform(2.0, 3.2), col)
            _draw_line(buf, w, h, mx, my, tx, ty, rng.uniform(1.1, 2.0), col)
    else:
        # Early-spring leafy twig cluster: fuller natural leaf density with real sky-peek gaps
        _draw_line(buf, w, h, w * 0.50, 8.0, w * 0.50, h * 0.86, 2.5, twig_rgb)
        twigs = [
            (w * 0.50, h * 0.22, w * 0.16, h * 0.48),
            (w * 0.50, h * 0.24, w * 0.84, h * 0.50),
            (w * 0.50, h * 0.44, w * 0.14, h * 0.72),
            (w * 0.50, h * 0.46, w * 0.86, h * 0.74),
            (w * 0.50, h * 0.66, w * 0.30, h * 0.92),
            (w * 0.50, h * 0.66, w * 0.70, h * 0.92),
        ]
        for x0, y0, x1, y1 in twigs:
            _draw_line(buf, w, h, x0, y0, x1, y1, 1.7, twig_rgb)
            n_leaves = 16
            for j in range(n_leaves):
                t = 0.20 + 0.80 * (j / max(1, n_leaves - 1))
                lx = x0 + (x1 - x0) * t + rng.uniform(-20, 20)
                ly = y0 + (y1 - y0) * t + rng.uniform(-18, 18)
                col = rng.choice(palette)
                col = tuple(max(0.0, min(1.0, c + rng.uniform(-0.045, 0.045))) for c in col)
                if kind == "ginkgo":
                    _draw_disk(
                        buf, w, h, lx, ly,
                        rng.uniform(10.5, 16.0), rng.uniform(8.0, 12.0),
                        rng.uniform(0, math.pi), col, 1.0,
                    )
                elif kind == "maple":
                    ang0 = rng.uniform(0, math.tau)
                    for lobe in (-0.85, 0.0, 0.85):
                        _draw_disk(
                            buf, w, h,
                            lx + math.cos(ang0 + lobe) * 5.5,
                            ly + math.sin(ang0 + lobe) * 5.5,
                            rng.uniform(8.0, 11.5), rng.uniform(4.0, 6.2),
                            ang0 + lobe, col, 1.0,
                        )
                else:
                    _draw_disk(
                        buf, w, h, lx, ly,
                        rng.uniform(11.0, 16.5), rng.uniform(5.8, 8.5),
                        rng.uniform(0, math.pi), col, 1.0,
                    )

    for y in range(h):
        for x in range(w):
            idx = (y * w + x) * 4
            if buf[idx + 3] == 0.0:
                c = palette[0]
                buf[idx] = c[0] * 0.85
                buf[idx + 1] = c[1] * 0.85
                buf[idx + 2] = c[2] * 0.85

    return _save_rgba_png(name, w, h, buf)


# ---------------------------------------------------------------------------
# 2. Material Helpers
# ---------------------------------------------------------------------------

def make_pbr_material(name: str, tex_path: Path, alpha_cutout: bool, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")

    img = bpy.data.images.load(str(tex_path), check_existing=True)
    img.pack()
    tex.image = img

    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.16

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if alpha_cutout:
        nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
        mat.use_backface_culling = False
        if hasattr(mat, "blend_method"):
            mat.blend_method = "CLIP"
        if hasattr(mat, "alpha_threshold"):
            mat.alpha_threshold = 0.42
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


# ---------------------------------------------------------------------------
# 3. 3D Botanical Tree & Hedge Geometry Builders (compact urban street proportions)
# ---------------------------------------------------------------------------

def _add_tube_segment(
    bm: bmesh.types.BMesh,
    uv_layer,
    p0: Vector,
    p1: Vector,
    r0: float,
    r1: float,
    sides: int,
    v0: float,
    v1: float,
):
    axis = p1 - p0
    if axis.length < 1e-4:
        return
    z_dir = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(z_dir.x) < 0.85 else Vector((0, 1, 0))
    x_dir = z_dir.cross(ref).normalized()
    y_dir = z_dir.cross(x_dir).normalized()

    ring0 = []
    ring1 = []
    for i in range(sides):
        ang = (i / sides) * math.tau
        d = x_dir * math.cos(ang) + y_dir * math.sin(ang)
        ring0.append(bm.verts.new(p0 + d * r0))
        ring1.append(bm.verts.new(p1 + d * r1))

    for i in range(sides):
        ni = (i + 1) % sides
        u0, u1 = i / sides, (i + 1) / sides
        f = bm.faces.new((ring0[i], ring0[ni], ring1[ni], ring1[i]))
        f.smooth = True
        for loop, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
            loop[uv_layer].uv = uv


def _add_foliage_sprig(
    bm: bmesh.types.BMesh,
    uv_layer,
    center: Vector,
    size_xy: float,
    size_z: float,
    rot_euler: Euler,
    cross_cards: int = 3,
):
    base_rot = rot_euler.to_matrix()
    for c_idx in range(cross_cards):
        yaw = (c_idx / cross_cards) * math.pi
        pitch = 0.25 if c_idx % 2 == 0 else -0.22
        m = base_rot @ Euler((pitch, 0.0, yaw), "XYZ").to_matrix()
        hw, hh = size_xy * 0.5, size_z * 0.5
        bend = size_xy * 0.14
        pts_local = [
            Vector((-hw, -bend, -hh)),
            Vector((0.0, bend * 0.5, -hh)),
            Vector((hw, -bend, -hh)),
            Vector((-hw, 0.0, 0.0)),
            Vector((0.0, bend, 0.0)),
            Vector((hw, 0.0, 0.0)),
            Vector((-hw, -bend * 0.6, hh)),
            Vector((0.0, bend * 0.4, hh)),
            Vector((hw, -bend * 0.6, hh)),
        ]
        uvs_grid = [
            (0.0, 0.0), (0.5, 0.0), (1.0, 0.0),
            (0.0, 0.5), (0.5, 0.5), (1.0, 0.5),
            (0.0, 1.0), (0.5, 1.0), (1.0, 1.0),
        ]
        verts = [bm.verts.new(center + m @ p) for p in pts_local]
        for q in [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 7, 6), (4, 5, 8, 7)]:
            f = bm.faces.new(tuple(verts[i] for i in q))
            f.smooth = True
            for loop, vi in zip(f.loops, q):
                loop[uv_layer].uv = uvs_grid[vi]


def build_tree_pair(
    species: str,
    age: str,
    bark_mat: bpy.types.Material,
    leaf_mat: bpy.types.Material,
    seed: int,
) -> tuple[bpy.types.Object, bpy.types.Object]:
    """Build Trunk + Canopy mesh objects with realistic urban Korean street tree proportions."""
    rng = random.Random(seed)
    age_cfg = {
        "young":  {"h_mul": 0.64, "r_mul": 0.60, "b_mul": 0.68, "sprigs": 56,  "card_mul": 0.80},
        "mid":    {"h_mul": 0.86, "r_mul": 0.84, "b_mul": 0.88, "sprigs": 96,  "card_mul": 0.96},
        "mature": {"h_mul": 1.08, "r_mul": 1.12, "b_mul": 1.08, "sprigs": 140, "card_mul": 1.10},
    }[age]

    # Compact realistic street-tree crown radii (total width 3.2..6.2m, fits Korean sidewalks!)
    sp_cfg = {
        "ginkgo":  {"h": 8.4, "r": 0.17, "fork_f": 0.30, "spread": 1.65, "boughs": 6, "up_bias": 0.82, "card": 1.35},
        "maple":   {"h": 6.2, "r": 0.14, "fork_f": 0.30, "spread": 1.85, "boughs": 6, "up_bias": 0.56, "card": 1.32},
        "cherry":  {"h": 6.4, "r": 0.16, "fork_f": 0.32, "spread": 2.15, "boughs": 6, "up_bias": 0.42, "card": 1.40},
        "zelkova": {"h": 7.8, "r": 0.20, "fork_f": 0.32, "spread": 2.05, "boughs": 7, "up_bias": 0.68, "card": 1.42},
        "pine":    {"h": 7.0, "r": 0.18, "fork_f": 0.38, "spread": 2.10, "boughs": 7, "up_bias": 0.22, "card": 1.62},
    }[species]

    H = sp_cfg["h"] * age_cfg["h_mul"]
    R0 = sp_cfg["r"] * age_cfg["r_mul"]
    fork_h = H * sp_cfg["fork_f"]
    spread = sp_cfg["spread"] * age_cfg["b_mul"]

    bm_trunk = bmesh.new()
    uv_trunk = bm_trunk.loops.layers.uv.new("UVMap")
    bm_canopy = bmesh.new()
    uv_canopy = bm_canopy.loops.layers.uv.new("UVMap")

    # Root flare + slightly organic trunk
    trunk_pts: list[tuple[Vector, float]] = []
    lean_ang = rng.uniform(0, math.tau)
    lean_amp = (0.38 if species == "pine" else 0.10) * age_cfg["b_mul"]
    n_seg = 5
    for i in range(n_seg + 1):
        t = i / n_seg
        z = t * fork_h
        sway = math.sin(t * math.pi * 0.9) * lean_amp
        px = math.cos(lean_ang) * sway + rng.uniform(-0.03, 0.03) * t
        py = math.sin(lean_ang) * sway + rng.uniform(-0.03, 0.03) * t
        flare = 1.30 if i == 0 else 1.0
        rad = R0 * flare * (1.0 - 0.30 * t)
        trunk_pts.append((Vector((px, py, z)), rad))

    for i in range(n_seg):
        _add_tube_segment(
            bm_trunk, uv_trunk,
            trunk_pts[i][0], trunk_pts[i + 1][0],
            trunk_pts[i][1], trunk_pts[i + 1][1],
            sides=8, v0=i * 0.14, v1=(i + 1) * 0.14,
        )

    fork_pt, fork_r = trunk_pts[-1]
    foliage_anchors: list[tuple[Vector, float]] = []

    if species in ("ginkgo", "pine"):
        # Central leader + tiered whorls (fuller, layered crown volume)
        leader_segs = 6
        cur = fork_pt
        cur_r = fork_r * 0.80
        for s in range(leader_segs):
            f = (s + 1) / leader_segs
            step_z = (H - fork_h) * (0.92 / leader_segs)
            nxt = cur + Vector((
                math.cos(lean_ang + s * 0.55) * (0.22 if species == "pine" else 0.06),
                math.sin(lean_ang + s * 0.55) * (0.22 if species == "pine" else 0.06),
                step_z,
            ))
            nxt_r = max(0.022, cur_r * 0.72)
            _add_tube_segment(bm_trunk, uv_trunk, cur, nxt, cur_r, nxt_r, 6, 0.45 + f * 0.4, 0.55 + f * 0.4)
            branches_here = 3 if species == "pine" else 3
            for k in range(branches_here):
                az = (s * 2.15 + k * (math.tau / branches_here)) + rng.uniform(-0.35, 0.35)
                # Pine is fuller in mid-upper tiers; ginkgo tapers gently upward
                taper = (1.05 - 0.52 * f) if species == "ginkgo" else (0.85 + 0.30 * math.sin(f * math.pi) - 0.25 * f)
                blen = spread * taper * rng.uniform(0.75, 1.18)
                b_up = (0.72 if species == "ginkgo" else 0.16) * blen
                b_mid = nxt + Vector((math.cos(az) * blen * 0.52, math.sin(az) * blen * 0.52, b_up * 0.52))
                b_tip = nxt + Vector((math.cos(az) * blen, math.sin(az) * blen, b_up + rng.uniform(-0.10, 0.28)))
                _add_tube_segment(bm_trunk, uv_trunk, nxt, b_mid, cur_r * 0.50, cur_r * 0.30, 5, 0.6, 0.8)
                _add_tube_segment(bm_trunk, uv_trunk, b_mid, b_tip, cur_r * 0.30, 0.016, 4, 0.8, 1.0)
                foliage_anchors.append((b_mid, 0.90))
                foliage_anchors.append((b_mid.lerp(b_tip, 0.55), 0.95))
                foliage_anchors.append((b_tip, 1.0 - 0.18 * f))
            cur, cur_r = nxt, nxt_r
        foliage_anchors.append((cur + Vector((0, 0, 0.15)), 0.95))
        foliage_anchors.append((cur + Vector((0, 0, 0.45)), 0.85))
    else:
        # Vase/rounded urban deciduous crown with BOTH inner crown leader shoots AND outer spreading boughs
        n_boughs = sp_cfg["boughs"]
        # Central inner crown shoots (prevents hollow Y-shape!)
        for ci in range(3):
            c_az = ci * (math.tau / 3.0) + rng.uniform(-0.3, 0.3)
            c_rad = spread * rng.uniform(0.28, 0.50)
            c_top = fork_pt + Vector((math.cos(c_az) * c_rad, math.sin(c_az) * c_rad, (H - fork_h) * rng.uniform(0.72, 0.98)))
            c_mid = fork_pt.lerp(c_top, 0.52)
            _add_tube_segment(bm_trunk, uv_trunk, fork_pt, c_mid, fork_r * 0.46, fork_r * 0.28, 5, 0.5, 0.75)
            _add_tube_segment(bm_trunk, uv_trunk, c_mid, c_top, fork_r * 0.28, 0.016, 4, 0.75, 1.0)
            foliage_anchors.append((c_mid.lerp(c_top, 0.45), 0.92))
            foliage_anchors.append((c_top, 1.0))

        for i in range(n_boughs):
            az = (i / n_boughs) * math.tau + rng.uniform(-0.24, 0.24)
            blen = spread * rng.uniform(0.76, 1.12)
            b_rise = (H - fork_h) * rng.uniform(0.58, 0.88)
            p_mid = fork_pt + Vector((math.cos(az) * blen * 0.48, math.sin(az) * blen * 0.48, b_rise * 0.55))
            p_end = fork_pt + Vector((math.cos(az) * blen, math.sin(az) * blen, b_rise))
            r_bough = fork_r * rng.uniform(0.45, 0.58)
            _add_tube_segment(bm_trunk, uv_trunk, fork_pt, p_mid, r_bough, r_bough * 0.56, 6, 0.45, 0.72)
            _add_tube_segment(bm_trunk, uv_trunk, p_mid, p_end, r_bough * 0.56, r_bough * 0.22, 5, 0.72, 0.95)
            foliage_anchors.append((p_mid.lerp(p_end, 0.4), 0.88))
            foliage_anchors.append((p_end, 1.0))
            for sub in (-0.60, 0.0, 0.60):
                s_az = az + sub + rng.uniform(-0.18, 0.18)
                s_len = blen * rng.uniform(0.32, 0.50)
                s_origin = p_mid.lerp(p_end, rng.uniform(0.38, 0.90))
                s_tip = s_origin + Vector((
                    math.cos(s_az) * s_len,
                    math.sin(s_az) * s_len,
                    s_len * sp_cfg["up_bias"] + rng.uniform(-0.08, 0.36),
                ))
                _add_tube_segment(bm_trunk, uv_trunk, s_origin, s_tip, r_bough * 0.24, 0.014, 4, 0.85, 1.0)
                foliage_anchors.append((s_origin.lerp(s_tip, 0.55), 0.85))
                foliage_anchors.append((s_tip, 0.92))

    # Populate dense-yet-airy foliage sprigs so crown reads full at 30m and light filters through at 2m
    target_sprigs = age_cfg["sprigs"]
    card_base = sp_cfg["card"] * age_cfg["card_mul"]
    for idx in range(target_sprigs):
        anchor, weight = foliage_anchors[idx % len(foliage_anchors)]
        jitter = Vector((
            rng.uniform(-0.55, 0.55),
            rng.uniform(-0.55, 0.55),
            rng.uniform(-0.28, 0.38) if species != "pine" else rng.uniform(-0.16, 0.22),
        )) * (0.65 * age_cfg["b_mul"])
        pos = anchor + jitter
        sz_xy = card_base * weight * rng.uniform(0.80, 1.18)
        sz_z = sz_xy * (0.62 if species == "pine" else 0.85)
        rot = Euler((
            rng.uniform(-0.35, 0.35),
            rng.uniform(-0.35, 0.35),
            rng.uniform(0.0, math.tau),
        ), "XYZ")
        _add_foliage_sprig(bm_canopy, uv_canopy, pos, sz_xy, sz_z, rot, cross_cards=2)

    prefix = f"Tree_{species.capitalize()}_{age.capitalize()}"
    m_trunk = bpy.data.meshes.new(prefix + "_TrunkMesh")
    bm_trunk.to_mesh(m_trunk)
    bm_trunk.free()
    obj_trunk = bpy.data.objects.new(prefix + "_Trunk", m_trunk)
    obj_trunk.data.materials.append(bark_mat)

    m_canopy = bpy.data.meshes.new(prefix + "_CanopyMesh")
    bm_canopy.to_mesh(m_canopy)
    bm_canopy.free()
    obj_canopy = bpy.data.objects.new(prefix + "_Canopy", m_canopy)
    obj_canopy.data.materials.append(leaf_mat)

    return obj_trunk, obj_canopy


def build_hedge_mesh(name: str, length: float, width: float, height: float, mat: bpy.types.Material, seed: int) -> bpy.types.Object:
    rng = random.Random(seed)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= length * 0.90
        v.co.y *= width * 0.72
        v.co.z = (v.co.z + 0.5) * height * 0.84
    for f in bm.faces:
        for loop in f.loops:
            loop[uv].uv = (0.5, 0.5)

    n_x = max(6, int(length / 0.32))
    for ix in range(n_x):
        fx = -length * 0.48 + (length * 0.96) * (ix / max(1, n_x - 1))
        for side in (-1, 0, 1):
            fy = side * width * 0.32 + rng.uniform(-0.08, 0.08)
            fz = height * rng.uniform(0.32, 0.92)
            rot = Euler((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, math.tau)), "XYZ")
            _add_foliage_sprig(bm, uv, Vector((fx, fy, fz)), rng.uniform(0.55, 0.85), rng.uniform(0.45, 0.70), rot, cross_cards=2)

    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    return obj


def build_weed_cluster(name: str, mat: bpy.types.Material, seed: int) -> bpy.types.Object:
    rng = random.Random(seed)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for k in range(6):
        ang = (k / 6.0) * math.tau + rng.uniform(-0.2, 0.2)
        dist = 0.0 if k == 0 else rng.uniform(0.08, 0.24)
        cx, cy = math.cos(ang) * dist, math.sin(ang) * dist
        w = rng.uniform(0.28, 0.46)
        h = rng.uniform(0.16, 0.32)
        rot = Euler((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), rng.uniform(0, math.tau)), "XYZ")
        _add_foliage_sprig(bm, uv, Vector((cx, cy, h * 0.48)), w, h, rot, cross_cards=2)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    return obj


# ---------------------------------------------------------------------------
# 4. Export, SHA-256 Logging, and Single-Pass Daylight Preview Render
# ---------------------------------------------------------------------------

def _sha256(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()


def _mesh_tri_count(obj: bpy.types.Object) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def _export_glb(objects: list[bpy.types.Object], glb_path: Path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_cameras=False,
        export_lights=False,
    )


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0

    bark_paths = {
        "ginkgo":  make_bark_texture("tex_bark_ginkgo",  (0.36, 0.33, 0.29), (0.21, 0.19, 0.17), 101),
        "maple":   make_bark_texture("tex_bark_maple",   (0.35, 0.31, 0.28), (0.24, 0.21, 0.19), 102),
        "cherry":  make_bark_texture("tex_bark_cherry",  (0.28, 0.20, 0.17), (0.17, 0.12, 0.10), 103, lenticels=True),
        "zelkova": make_bark_texture("tex_bark_zelkova", (0.41, 0.39, 0.35), (0.28, 0.26, 0.23), 104),
        "pine":    make_bark_texture("tex_bark_pine",    (0.30, 0.25, 0.21), (0.18, 0.14, 0.12), 105, upper_rgb=(0.50, 0.29, 0.19)),
    }
    leaf_paths = {
        "ginkgo": make_leaf_cluster_texture(
            "tex_leaves_ginkgo_spring", "ginkgo",
            [(0.34, 0.44, 0.19), (0.40, 0.49, 0.22), (0.27, 0.36, 0.16)],
            (0.28, 0.24, 0.20), 201,
        ),
        "maple": make_leaf_cluster_texture(
            "tex_leaves_maple_spring", "maple",
            [(0.33, 0.39, 0.19), (0.40, 0.35, 0.20), (0.27, 0.34, 0.17)],
            (0.26, 0.22, 0.19), 202,
        ),
        "cherry": make_leaf_cluster_texture(
            "tex_leaves_cherry_spring", "cherry",
            [(0.31, 0.40, 0.21), (0.37, 0.45, 0.25), (0.24, 0.33, 0.17), (0.76, 0.64, 0.66)],
            (0.24, 0.18, 0.16), 203,
        ),
        "zelkova": make_leaf_cluster_texture(
            "tex_leaves_zelkova_spring", "zelkova",
            [(0.27, 0.37, 0.18), (0.33, 0.43, 0.22), (0.21, 0.30, 0.15)],
            (0.29, 0.26, 0.23), 204,
        ),
        "pine": make_leaf_cluster_texture(
            "tex_needles_pine", "pine",
            [(0.17, 0.27, 0.14), (0.22, 0.33, 0.17), (0.28, 0.38, 0.19), (0.14, 0.22, 0.12)],
            (0.32, 0.21, 0.15), 205,
        ),
        "hedge": make_leaf_cluster_texture(
            "tex_hedge_boxwood", "hedge",
            [(0.19, 0.29, 0.14), (0.25, 0.35, 0.18), (0.15, 0.24, 0.12)],
            (0.22, 0.19, 0.15), 206,
        ),
        "weed": make_leaf_cluster_texture(
            "tex_weed_spring", "weed",
            [(0.28, 0.37, 0.18), (0.45, 0.41, 0.27), (0.34, 0.43, 0.21), (0.50, 0.44, 0.30)],
            (0.36, 0.32, 0.22), 207,
        ),
    }

    bark_mats = {k: make_pbr_material(f"Mat_Bark_{k}", p, False, 0.88) for k, p in bark_paths.items()}
    leaf_mats = {k: make_pbr_material(f"Mat_Leaf_{k}", p, True, 0.76) for k, p in leaf_paths.items()}

    species_list = ["ginkgo", "maple", "cherry", "zelkova", "pine"]
    ages = ["young", "mid", "mature"]
    manifest = {"season": "2026-03-early-spring", "blender": bpy.app.version_string, "assets": []}

    for row, sp in enumerate(species_list):
        for col, age in enumerate(ages):
            seed = 1000 + row * 37 + col * 13
            o_trunk, o_canopy = build_tree_pair(sp, age, bark_mats[sp], leaf_mats[sp], seed)
            scene.collection.objects.link(o_trunk)
            scene.collection.objects.link(o_canopy)
            bpy.context.view_layer.update()

            tris_t = _mesh_tri_count(o_trunk)
            tris_c = _mesh_tri_count(o_canopy)
            all_z = [v.co.z for o in (o_trunk, o_canopy) for v in o.data.vertices]
            all_x = [v.co.x for o in (o_trunk, o_canopy) for v in o.data.vertices]
            all_y = [v.co.y for o in (o_trunk, o_canopy) for v in o.data.vertices]
            h_m = round(max(all_z) - min(all_z), 2)
            w_m = round(max(max(all_x) - min(all_x), max(all_y) - min(all_y)), 2)

            asset_name = f"tree_{sp}_{age}"
            glb_path = GLB_DIR / f"{asset_name}.glb"
            _export_glb([o_trunk, o_canopy], glb_path)

            manifest["assets"].append({
                "name": asset_name,
                "species": sp,
                "age": age,
                "file": f"assets/blender/nature/glb/{asset_name}.glb",
                "trunk_tris": tris_t,
                "canopy_tris": tris_c,
                "total_tris": tris_t + tris_c,
                "height_m": h_m,
                "width_m": w_m,
                "sha256": _sha256(glb_path),
            })

            gx = (row - 2.0) * 7.5
            gy = (col - 1.0) * 8.5
            o_trunk.location = (gx, gy, 0.0)
            o_canopy.location = (gx, gy, 0.0)

    extras = [
        ("hedge_boxwood_section", build_hedge_mesh("Hedge_Boxwood", 2.4, 0.75, 1.05, leaf_mats["hedge"], 501), (-5.0, 12.0, 0.0)),
        ("hedge_cypress_section", build_hedge_mesh("Hedge_Cypress", 2.4, 0.90, 1.65, leaf_mats["pine"], 502), (0.0, 12.0, 0.0)),
        ("weed_tuft_spring", build_weed_cluster("Weed_Tuft_Spring", leaf_mats["weed"], 503), (5.0, 12.0, 0.0)),
    ]
    for name, obj, stage_pos in extras:
        scene.collection.objects.link(obj)
        bpy.context.view_layer.update()
        tris = _mesh_tri_count(obj)
        all_z = [v.co.z for v in obj.data.vertices]
        all_x = [v.co.x for v in obj.data.vertices]
        glb_path = GLB_DIR / f"{name}.glb"
        _export_glb([obj], glb_path)
        manifest["assets"].append({
            "name": name,
            "species": name,
            "age": "standard",
            "file": f"assets/blender/nature/glb/{name}.glb",
            "trunk_tris": 0,
            "canopy_tris": tris,
            "total_tris": tris,
            "height_m": round(max(all_z) - min(all_z), 2),
            "width_m": round(max(all_x) - min(all_x), 2),
            "sha256": _sha256(glb_path),
        })
        obj.location = stage_pos

    (OUT_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_DIR / "nature_assets.blend"))

    bpy.ops.mesh.primitive_plane_add(size=80.0, location=(0, 2, 0))
    ground = bpy.context.active_object
    gmat = bpy.data.materials.new("PreviewGround")
    gmat.use_nodes = True
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.52, 0.50, 0.47, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.92
    ground.data.materials.append(gmat)

    world = bpy.data.worlds.new("DayWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.64, 0.78, 0.94, 1.0)
        bg.inputs["Strength"].default_value = 1.0

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = 3.2
    sun_obj = bpy.data.objects.new("Sun", sun_data)
    sun_obj.rotation_euler = Euler((math.radians(48), math.radians(15), math.radians(-35)), "XYZ")
    scene.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    cam_obj.location = (0.0, -32.0, 11.5)
    direction = Vector((0.0, 1.0, 3.8)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.filepath = str(RENDER_DIR / "species_grid.png")
    bpy.ops.render.render(write_still=True)

    print(f"[nature_blender] Generated {len(manifest['assets'])} refined GLBs and preview render.")


if __name__ == "__main__":
    main()
