"""Scripted headless Blender 5.2+ generator for Lane `facade` (S1-facade-1) Korean architectural props & shared windows.

Run ONE Blender process at a time:
  "%LOCALAPPDATA%\\Programs\\Blender\\blender.exe" --background --python C:\\Users\\권을\\Documents\\ro\\.worktrees\\facade\\assets\\blender\\facade\\build_facade_meshes.py

Conventions:
  - 1 Blender unit = 1 metre.
  - Pivot at bottom-center (0, 0, 0); +Z is up in Blender (+Y in glTF Y-up).
  - Primary front face faces -Y in Blender (+Z in glTF Y-up, ForwardYawDeg = 0 for MeshTemplates).
  - Clean tri-planar box UVs, outward normals, per-face smooth/flat shading,
    and PBR Principled BSDF materials exported to GLB.
  - Renders ONE clean studio preview PNG per mesh sequentially (never in parallel)
    into assets/blender/facade/previews/<name>.png.
"""

from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

OUT_DIR = Path(__file__).resolve().parent
PREVIEW_DIR = OUT_DIR / "previews"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    metallic: float = 0.0,
    roughness: float = 0.5,
    alpha: float = 1.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if "Alpha" in bsdf.inputs and alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            if hasattr(mat, "blend_method"):
                mat.blend_method = "BLEND"
    return mat


def apply_box_uvs(bm: bmesh.types.BMesh, scale: float = 1.0) -> None:
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay and ax >= az:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)


def finalize_bmesh_object(
    name: str,
    bm: bmesh.types.BMesh,
    materials: list[bpy.types.Material],
) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    apply_box_uvs(bm, scale=1.0)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in materials:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def bm_add_box(
    bm: bmesh.types.BMesh,
    size: tuple[float, float, float],
    center: tuple[float, float, float],
    mat_idx: int = 0,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    smooth: bool = False,
) -> list[bmesh.types.BMFace]:
    sx, sy, sz = size
    mat = (
        Matrix.Translation(Vector(center))
        @ Euler(rot, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((sx, sy, sz, 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_idx
        f.smooth = smooth
    return faces


def _merge_tmp_bm(
    dst: bmesh.types.BMesh,
    tmp: bmesh.types.BMesh,
    mat_idx: int,
    smooth: bool,
) -> list[bmesh.types.BMFace]:
    vmap = {v: dst.verts.new(v.co) for v in tmp.verts}
    out_faces: list[bmesh.types.BMFace] = []
    for f in tmp.faces:
        nf = dst.faces.new([vmap[v] for v in f.verts])
        nf.material_index = mat_idx
        nf.smooth = smooth
        out_faces.append(nf)
    tmp.free()
    return out_faces


def bm_add_chamfered_box(
    bm: bmesh.types.BMesh,
    size: tuple[float, float, float],
    center: tuple[float, float, float],
    chamfer: float,
    mat_idx: int = 0,
    smooth: bool = False,
) -> list[bmesh.types.BMFace]:
    """Axis-aligned box with 1-segment chamfer on all edges (clean architectural bevel, low tris)."""
    tmp = bmesh.new()
    sx, sy, sz = size
    bmesh.ops.create_cube(tmp, size=1.0, matrix=Matrix.Diagonal((sx, sy, sz, 1.0)))
    bmesh.ops.bevel(
        tmp,
        geom=list(tmp.edges),
        offset=chamfer,
        offset_type="OFFSET",
        segments=1,
        profile=0.5,
        affect="EDGES",
        clamp_overlap=True,
    )
    bmesh.ops.translate(tmp, verts=tmp.verts, vec=Vector(center))
    return _merge_tmp_bm(bm, tmp, mat_idx, smooth)


def bm_add_cylinder(
    bm: bmesh.types.BMesh,
    radius1: float,
    radius2: float,
    depth: float,
    center: tuple[float, float, float],
    segments: int = 12,
    mat_idx: int = 0,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    cap_ends: bool = True,
    smooth_sides: bool = True,
) -> list[bmesh.types.BMFace]:
    tmp = bmesh.new()
    mat = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    bmesh.ops.create_cone(
        tmp,
        cap_ends=cap_ends,
        cap_tris=False,
        segments=segments,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
        matrix=mat,
    )
    vmap = {v: bm.verts.new(v.co) for v in tmp.verts}
    out_faces: list[bmesh.types.BMFace] = []
    for f in tmp.faces:
        nf = bm.faces.new([vmap[v] for v in f.verts])
        nf.material_index = mat_idx
        nf.smooth = smooth_sides and (len(f.verts) == 4)
        out_faces.append(nf)
    tmp.free()
    return out_faces


def bm_add_ring_tube(
    bm: bmesh.types.BMesh,
    major_radius: float,
    minor_radius: float,
    center: tuple[float, float, float],
    major_segs: int = 14,
    minor_segs: int = 3,
    axis: str = "Y",
    mat_idx: int = 0,
    smooth: bool = True,
) -> list[bmesh.types.BMFace]:
    """Watertight low-poly torus/ring centered at `center`, lying perpendicular to `axis`."""
    cx, cy, cz = center
    rings = []
    for i in range(major_segs):
        theta = 2.0 * math.pi * i / major_segs
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_segs):
            phi = 2.0 * math.pi * j / minor_segs
            cp, sp = math.cos(phi), math.sin(phi)
            r = major_radius + minor_radius * cp
            off = minor_radius * sp
            if axis == "Y":
                co = (cx + r * ct, cy + off, cz + r * st)
            elif axis == "Z":
                co = (cx + r * ct, cy + r * st, cz + off)
            else:
                co = (cx + off, cy + r * ct, cz + r * st)
            ring.append(bm.verts.new(co))
        rings.append(ring)

    faces = []
    for i in range(major_segs):
        r0 = rings[i]
        r1 = rings[(i + 1) % major_segs]
        for j in range(minor_segs):
            jn = (j + 1) % minor_segs
            f = bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))
            f.material_index = mat_idx
            f.smooth = smooth
            faces.append(f)
    return faces


def bm_add_cylinder_between(
    bm: bmesh.types.BMesh,
    p0: Vector,
    p1: Vector,
    radius: float,
    segments: int = 8,
    mat_idx: int = 0,
    cap_ends: bool = True,
) -> list[bmesh.types.BMFace]:
    vec = p1 - p0
    length = vec.length
    mid = (p0 + p1) * 0.5
    quat = Vector((0.0, 0.0, 1.0)).rotation_difference(vec.normalized())
    euler = quat.to_euler("XYZ")
    return bm_add_cylinder(
        bm,
        radius,
        radius,
        length,
        (mid.x, mid.y, mid.z),
        segments=segments,
        mat_idx=mat_idx,
        rot=(euler.x, euler.y, euler.z),
        cap_ends=cap_ends,
        smooth_sides=True,
    )


def bm_add_lathe(
    bm: bmesh.types.BMesh,
    profile: list[tuple[float, float]],
    segments: int = 16,
    mat_idx: int = 0,
    smooth_bands: set[int] | None = None,
) -> list[bmesh.types.BMFace]:
    """Revolve (radius, z) profile around Z axis; supports r=0 pole caps."""
    rings: list[list[bmesh.types.BMVert]] = []
    for r, z in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0.0, 0.0, z))])
        else:
            ring = []
            for i in range(segments):
                ang = 2.0 * math.pi * i / segments
                ring.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), z)))
            rings.append(ring)

    faces: list[bmesh.types.BMFace] = []
    for k in range(len(rings) - 1):
        a = rings[k]
        b = rings[k + 1]
        is_smooth = True if smooth_bands is None else (k in smooth_bands)
        if len(a) == 1 and len(b) == segments:
            pole = a[0]
            for i in range(segments):
                f = bm.faces.new((pole, b[(i + 1) % segments], b[i]))
                f.material_index = mat_idx
                f.smooth = False
                faces.append(f)
        elif len(a) == segments and len(b) == 1:
            pole = b[0]
            for i in range(segments):
                f = bm.faces.new((a[i], a[(i + 1) % segments], pole))
                f.material_index = mat_idx
                f.smooth = is_smooth
                faces.append(f)
        else:
            for i in range(segments):
                inext = (i + 1) % segments
                f = bm.faces.new((a[i], a[inext], b[inext], b[i]))
                f.material_index = mat_idx
                f.smooth = is_smooth
                faces.append(f)
    return faces


# ---------------------------------------------------------------------------
# 1. Korean Outdoor AC Condenser (0.85m W x 0.62m H x 0.34m D, <= 800 tris)
# ---------------------------------------------------------------------------
def build_ac_outdoor_unit() -> bpy.types.Object:
    mats = [
        make_mat("AcBodyPaint", (0.86, 0.85, 0.81, 1.0), metallic=0.14, roughness=0.40),  # 0
        make_mat("AcDarkCavity", (0.04, 0.045, 0.055, 1.0), metallic=0.15, roughness=0.78),  # 1
        make_mat("AcGrilleGrey", (0.20, 0.22, 0.25, 1.0), metallic=0.42, roughness=0.42),  # 2
        make_mat("AcBracketSteel", (0.38, 0.41, 0.45, 1.0), metallic=0.72, roughness=0.44),  # 3
        make_mat("AcPipeInsulation", (0.10, 0.11, 0.12, 1.0), metallic=0.05, roughness=0.78),  # 4
        make_mat("AcBrassValve", (0.76, 0.58, 0.22, 1.0), metallic=0.88, roughness=0.28),  # 5
        make_mat("AcCoilFins", (0.48, 0.50, 0.54, 1.0), metallic=0.74, roughness=0.48),  # 6
    ]
    bm = bmesh.new()

    # Exact bounding envelope:
    # X: -0.425 .. +0.425 (0.850m W)
    # Y: -0.170 .. +0.170 (0.340m D, front face at -Y)
    # Z:  0.000 ..  0.620 (0.620m H)

    # Main cabinet sheet-metal body: X [-0.417, +0.365] (W=0.782m), Y [-0.145, +0.145], Z [0.055, 0.595]
    bm_add_chamfered_box(bm, (0.782, 0.290, 0.540), (-0.026, 0.0, 0.325), chamfer=0.012, mat_idx=0)

    # Stamped overhanging top cap lid: X [-0.425, +0.373] (W=0.798m), Z [0.592, 0.620]
    bm_add_box(bm, (0.798, 0.308, 0.028), (-0.026, 0.0, 0.606), mat_idx=0)

    # Recessed rear & left condenser coil fin blocks (kept strictly inside X=-0.425)
    bm_add_box(bm, (0.58, 0.014, 0.44), (-0.055, 0.148, 0.325), mat_idx=6)
    bm_add_box(bm, (0.014, 0.22, 0.44), (-0.416, 0.0, 0.325), mat_idx=6)

    # Fan assembly on left-center of front face (-Y): center X=-0.142, Z=0.325
    fan_x, fan_z = -0.142, 0.325
    # Dark recessed circular fan cavity backing
    bm_add_cylinder(
        bm,
        radius1=0.205,
        radius2=0.205,
        depth=0.018,
        center=(fan_x, -0.145, fan_z),
        segments=14,
        mat_idx=1,
        rot=(math.pi / 2, 0.0, 0.0),
        smooth_sides=True,
    )
    # Recessed circular fan shroud bezel ring (proud to Y=-0.169)
    bm_add_ring_tube(
        bm,
        major_radius=0.214,
        minor_radius=0.015,
        center=(fan_x, -0.155, fan_z),
        major_segs=14,
        minor_segs=4,
        axis="Y",
        mat_idx=0,
        smooth=True,
    )
    # Inner fan motor hub + 3 pitched fan blades visible behind grille
    bm_add_cylinder(
        bm,
        radius1=0.050,
        radius2=0.046,
        depth=0.022,
        center=(fan_x, -0.153, fan_z),
        segments=8,
        mat_idx=2,
        rot=(math.pi / 2, 0.0, 0.0),
        smooth_sides=True,
    )
    for k in range(3):
        ang = math.radians(25 + k * 120)
        bx = fan_x + 0.112 * math.cos(ang)
        bz = fan_z + 0.112 * math.sin(ang)
        bm_add_box(
            bm,
            (0.130, 0.008, 0.056),
            (bx, -0.151, bz),
            mat_idx=2,
            rot=(math.radians(22), ang, 0.0),
        )

    # Radial grille guard: 2 concentric wire rings + 4 radial spider spokes cleanly clipped inside shroud
    for r_ring in (0.102, 0.164):
        bm_add_ring_tube(
            bm,
            major_radius=r_ring,
            minor_radius=0.0052,
            center=(fan_x, -0.164, fan_z),
            major_segs=12,
            minor_segs=3,
            axis="Y",
            mat_idx=2,
            smooth=False,
        )
    for deg in (0, 45, 90, 135):
        bm_add_box(
            bm,
            (0.402, 0.006, 0.007),
            (fan_x, -0.166, fan_z),
            mat_idx=2,
            rot=(0.0, math.radians(deg), 0.0),
        )

    # Right-side front service panel recess + 4 angled service louver slats
    bm_add_box(bm, (0.205, 0.010, 0.44), (0.236, -0.146, 0.325), mat_idx=0)
    for i in range(4):
        lz = 0.42 + i * 0.036
        bm_add_box(
            bm,
            (0.148, 0.018, 0.011),
            (0.236, -0.152, lz),
            mat_idx=2,
            rot=(math.radians(-28), 0.0, 0.0),
        )
    # Recessed side carry handle pocket on right panel
    bm_add_box(bm, (0.016, 0.095, 0.036), (0.365, -0.02, 0.45), mat_idx=1)

    # Right-side (+X) service valve cover + twin insulated refrigerant pipe stubs reaching exact X=+0.425
    bm_add_box(bm, (0.032, 0.135, 0.165), (0.381, 0.015, 0.175), mat_idx=2)
    for pz, pr in ((0.205, 0.016), (0.145, 0.012)):
        bm_add_cylinder(
            bm,
            radius1=pr,
            radius2=pr,
            depth=0.044,
            center=(0.398, 0.015, pz),
            segments=6,
            mat_idx=4,
            rot=(0.0, math.pi / 2, 0.0),
        )
        bm_add_cylinder(
            bm,
            radius1=pr * 0.72,
            radius2=pr * 0.72,
            depth=0.012,
            center=(0.419, 0.015, pz),
            segments=6,
            mat_idx=5,
            rot=(0.0, math.pi / 2, 0.0),
        )

    # Painted steel L-brackets (left & right): horizontal base rails Z [0.00, 0.055] + vertical rear wall arms Y=+0.170
    for bx in (-0.275, 0.220):
        bm_add_box(bm, (0.052, 0.330, 0.018), (bx, 0.005, 0.009), mat_idx=3)
        bm_add_box(bm, (0.044, 0.270, 0.042), (bx, 0.0, 0.036), mat_idx=3)
        bm_add_box(bm, (0.048, 0.022, 0.360), (bx, 0.159, 0.180), mat_idx=3)

    return finalize_bmesh_object("FacadeAcOutdoorUnit", bm, mats)


# ---------------------------------------------------------------------------
# 2. Korean Cylindrical Stainless Rooftop Water Tank (1.45m D x 1.75m H, <= 900 tris)
# ---------------------------------------------------------------------------
def build_rooftop_water_tank() -> bpy.types.Object:
    mats = [
        make_mat("TankStainless", (0.80, 0.83, 0.86, 1.0), metallic=0.90, roughness=0.22),  # 0
        make_mat("TankAngleSteel", (0.32, 0.35, 0.39, 1.0), metallic=0.74, roughness=0.45),  # 1
        make_mat("TankGasketBlack", (0.10, 0.11, 0.12, 1.0), metallic=0.05, roughness=0.78),  # 2
        make_mat("TankPipeGrey", (0.46, 0.49, 0.52, 1.0), metallic=0.38, roughness=0.44),  # 3
    ]
    bm = bmesh.new()

    # Exact bounding envelope (16 radial segments = divisible by 4 -> exact 1.450m in both X and Y):
    # X, Y: -0.725 .. +0.725 (1.450m D)
    # Z:     0.000 ..  1.750 (1.750m H)

    profile = [
        (0.0, 0.355),     # 0: bottom dish center
        (0.695, 0.355),   # 1: base rim
        (0.700, 0.560),   # 2: rib 1 bottom
        (0.725, 0.585),   # 3: rib 1 peak (outer D = 1.450m)
        (0.700, 0.610),   # 4: rib 1 top
        (0.700, 0.875),   # 5: rib 2 bottom
        (0.725, 0.900),   # 6: rib 2 peak (outer D = 1.450m)
        (0.700, 0.925),   # 7: rib 2 top
        (0.700, 1.190),   # 8: rib 3 bottom
        (0.725, 1.215),   # 9: rib 3 peak (outer D = 1.450m)
        (0.700, 1.240),   # 10: rib 3 top
        (0.705, 1.445),   # 11: upper rolled shoulder rim
        (0.500, 1.565),   # 12: dome slope mid
        (0.240, 1.640),   # 13: dome upper
        (0.0, 1.665),     # 14: dome apex
    ]
    # Keep rib bevel bands crisp so the 3 stiffening ribs catch sharp specular highlights!
    rib_bands = {2, 3, 5, 6, 8, 9}
    smooth_bands = {k for k in range(1, len(profile) - 1) if k not in rib_bands}
    bm_add_lathe(bm, profile, segments=16, mat_idx=0, smooth_bands=smooth_bands)

    # Top circular manhole hatch collar + gasket + lid + hinge + handle (reaches exact Z=1.750)
    hx, hy = 0.0, -0.06
    bm_add_cylinder(
        bm,
        radius1=0.225,
        radius2=0.220,
        depth=0.095,
        center=(hx, hy, 1.655),
        segments=12,
        mat_idx=0,
        cap_ends=False,
        smooth_sides=True,
    )
    bm_add_cylinder(
        bm,
        radius1=0.242,
        radius2=0.242,
        depth=0.016,
        center=(hx, hy, 1.702),
        segments=12,
        mat_idx=2,
        cap_ends=True,
        smooth_sides=True,
    )
    bm_add_cylinder(
        bm,
        radius1=0.248,
        radius2=0.236,
        depth=0.024,
        center=(hx, hy, 1.722),
        segments=12,
        mat_idx=0,
        cap_ends=True,
        smooth_sides=True,
    )
    bm_add_box(bm, (0.08, 0.05, 0.032), (hx, hy + 0.245, 1.716), mat_idx=1)
    bm_add_box(bm, (0.14, 0.018, 0.014), (hx, hy - 0.11, 1.743), mat_idx=1)
    bm_add_box(bm, (0.018, 0.018, 0.018), (hx - 0.06, hy - 0.11, 1.735), mat_idx=1)
    bm_add_box(bm, (0.018, 0.018, 0.018), (hx + 0.06, hy - 0.11, 1.735), mat_idx=1)

    # Lower side outlet pipe stub (kept inside 1.45m envelope)
    bm_add_cylinder(
        bm,
        radius1=0.034,
        radius2=0.034,
        depth=0.14,
        center=(0.645, 0.0, 0.44),
        segments=8,
        mat_idx=3,
        rot=(0.0, math.pi / 2, 0.0),
    )

    # 4-legged steel angle-iron stand (Z: 0.000..0.365)
    leg_r = 0.59
    leg_angles = [math.radians(a) for a in (45, 135, 225, 315)]
    leg_pts = [(leg_r * math.cos(a), leg_r * math.sin(a)) for a in leg_angles]

    for a, (lx, ly) in zip(leg_angles, leg_pts):
        flange_w = 0.062
        flange_t = 0.012
        for fang in (a + math.radians(45), a - math.radians(45)):
            ox = lx - 0.022 * math.cos(fang)
            oy = ly - 0.022 * math.sin(fang)
            bm_add_box(
                bm,
                (flange_w, flange_t, 0.365),
                (ox, oy, 0.1825),
                mat_idx=1,
                rot=(0.0, 0.0, fang),
            )
        bm_add_box(bm, (0.11, 0.11, 0.016), (lx, ly, 0.008), mat_idx=1, rot=(0.0, 0.0, a))

    # Perimeter horizontal tie-bars & top cradle support beams
    for z_bar, bar_h, bar_t in ((0.14, 0.042, 0.016), (0.342, 0.044, 0.036)):
        for i in range(4):
            x0, y0 = leg_pts[i]
            x1, y1 = leg_pts[(i + 1) % 4]
            mx, my = (x0 + x1) * 0.5, (y0 + y1) * 0.5
            seg_len = math.hypot(x1 - x0, y1 - y0)
            seg_ang = math.atan2(y1 - y0, x1 - x0)
            bm_add_box(
                bm,
                (seg_len, bar_t, bar_h),
                (mx, my, z_bar),
                mat_idx=1,
                rot=(0.0, 0.0, seg_ang),
            )

    for diag_ang in (math.radians(45), math.radians(-45)):
        bm_add_box(
            bm,
            (leg_r * 2.0, 0.038, 0.036),
            (0.0, 0.0, 0.342),
            mat_idx=1,
            rot=(0.0, 0.0, diag_ang),
        )

    return finalize_bmesh_object("FacadeRooftopWaterTank", bm, mats)


# ---------------------------------------------------------------------------
# 3. Korean Yellow-Piped City Gas Meter Box (0.42m W x 0.56m H x 0.24m D, <= 450 tris)
# ---------------------------------------------------------------------------
def build_gas_meter_box() -> bpy.types.Object:
    mats = [
        make_mat("GasCabinetSteel", (0.78, 0.80, 0.78, 1.0), metallic=0.35, roughness=0.42),  # 0
        make_mat("GasPipeYellow", (0.94, 0.72, 0.06, 1.0), metallic=0.22, roughness=0.34),  # 1
        make_mat("GasRegulatorMetal", (0.58, 0.62, 0.66, 1.0), metallic=0.76, roughness=0.34),  # 2
        make_mat("GasWindowFrame", (0.14, 0.16, 0.18, 1.0), metallic=0.30, roughness=0.48),  # 3
        make_mat("GasWindowGlass", (0.20, 0.28, 0.34, 1.0), metallic=0.15, roughness=0.10),  # 4
        make_mat("GasValveRed", (0.78, 0.13, 0.09, 1.0), metallic=0.20, roughness=0.36),  # 5
    ]
    bm = bmesh.new()

    # Exact bounding envelope:
    # X: -0.210 .. +0.210 (0.420m W)
    # Y: -0.120 .. +0.120 (0.240m D, front door at -Y, wall mounting back at +Y)
    # Z:  0.000 ..  0.560 (0.560m H)

    bm_add_box(bm, (0.31, 0.206, 0.37), (-0.055, 0.015, 0.28), mat_idx=0)
    bm_add_box(bm, (0.26, 0.008, 0.41), (-0.055, 0.116, 0.28), mat_idx=0)

    # Beveled front cabinet door (front face at Y=-0.116 so bezel/latch sit proud within Y=-0.120)
    bm_add_chamfered_box(
        bm,
        (0.302, 0.028, 0.358),
        (-0.055, -0.102, 0.28),
        chamfer=0.007,
        mat_idx=0,
    )
    # Meter reading glass window bezel + dark glass + latch knob (proud of door, max front at Y=-0.120)
    bm_add_box(bm, (0.140, 0.006, 0.082), (-0.055, -0.1165, 0.345), mat_idx=3)
    bm_add_box(bm, (0.118, 0.004, 0.062), (-0.055, -0.1180, 0.345), mat_idx=4)
    bm_add_box(bm, (0.018, 0.010, 0.044), (0.068, -0.1150, 0.275), mat_idx=3)

    # Top & bottom yellow city-gas riser pipes on right side (+X) running full Z [0.00, 0.56]
    rx, ry = 0.158, 0.022
    bm_add_cylinder(bm, 0.022, 0.022, 0.56, (rx, ry, 0.28), segments=10, mat_idx=1)
    # Secondary yellow riser stubs emerging top & bottom of cabinet
    bm_add_cylinder(bm, 0.018, 0.018, 0.095, (-0.115, 0.032, 0.0475), segments=8, mat_idx=1)
    bm_add_cylinder(bm, 0.018, 0.018, 0.095, (-0.115, 0.032, 0.5125), segments=8, mat_idx=1)
    # Horizontal yellow union branch into cabinet side
    bm_add_cylinder(
        bm, 0.019, 0.019, 0.08, (0.125, ry, 0.215), segments=8, mat_idx=1, rot=(0.0, math.pi / 2, 0.0)
    )
    # Hex union collars + wall clamps
    for uz in (0.085, 0.475):
        bm_add_cylinder(bm, 0.030, 0.030, 0.026, (rx, ry, uz), segments=6, mat_idx=1, smooth_sides=False)
    for cz in (0.14, 0.43):
        bm_add_box(bm, (0.068, 0.086, 0.022), (rx, 0.072, cz), mat_idx=2)

    # Cylindrical gas pressure regulator (조정기) reaching exact X=+0.210 (12-seg -> exact radius along X)
    bm_add_cylinder(
        bm, 0.052, 0.052, 0.064, (rx, -0.022, 0.325), segments=12, mat_idx=2, rot=(math.pi / 2, 0.0, 0.0)
    )
    bm_add_cylinder(
        bm, 0.028, 0.024, 0.026, (rx, -0.064, 0.325), segments=8, mat_idx=2, rot=(math.pi / 2, 0.0, 0.0)
    )
    # Red emergency shutoff valve handle
    bm_add_box(bm, (0.062, 0.014, 0.016), (rx - 0.01, -0.014, 0.215), mat_idx=5)

    return finalize_bmesh_object("FacadeGasMeterBox", bm, mats)


# ---------------------------------------------------------------------------
# 4. Korean Apartment 1F Stone-Portal Lobby Canopy (3.6m W x 1.8m D x 0.45m H, <= 500 tris)
# ---------------------------------------------------------------------------
def build_apt_entrance_canopy() -> bpy.types.Object:
    mats = [
        make_mat("CanopyGranite", (0.76, 0.74, 0.70, 1.0), metallic=0.04, roughness=0.66),  # 0
        make_mat("CanopyGraniteTrim", (0.52, 0.50, 0.47, 1.0), metallic=0.05, roughness=0.72),  # 1
        make_mat("CanopyDarkMetal", (0.14, 0.16, 0.19, 1.0), metallic=0.82, roughness=0.32),  # 2
        make_mat("CanopyFrostedGlass", (0.74, 0.85, 0.90, 1.0), metallic=0.08, roughness=0.20, alpha=0.80),  # 3
    ]
    bm = bmesh.new()

    # Exact bounding envelope:
    # X: -1.800 .. +1.800 (3.600m W)
    # Y: -0.900 .. +0.900 (1.800m D; +Y = building wall ledger, -Y = front projecting edge)
    # Z:  0.000 ..  0.450 (0.450m H)

    # 1) Chamfered stone fascia U-frame + rear wall ledger (Z: 0.00..0.28m)
    bm_add_chamfered_box(bm, (3.60, 0.30, 0.28), (0.0, -0.75, 0.14), chamfer=0.028, mat_idx=0)
    for sx in (-1.0, 1.0):
        bm_add_chamfered_box(bm, (0.32, 1.26, 0.28), (sx * 1.64, 0.03, 0.14), chamfer=0.024, mat_idx=0)
    bm_add_box(bm, (3.60, 0.24, 0.29), (0.0, 0.78, 0.145), mat_idx=0)

    # Recessed dark granite shadow reveal along lower front & side soffit
    bm_add_box(bm, (3.32, 0.04, 0.04), (0.0, -0.60, 0.02), mat_idx=1)
    for sx in (-1.0, 1.0):
        bm_add_box(bm, (0.04, 1.26, 0.04), (sx * 1.48, 0.03, 0.02), mat_idx=1)

    # Dark anodized metal coping / drip-edge flashing along top front & sides
    bm_add_box(bm, (3.60, 0.055, 0.030), (0.0, -0.872, 0.290), mat_idx=2)
    for sx in (-1.0, 1.0):
        bm_add_box(bm, (0.055, 1.76, 0.030), (sx * 1.772, 0.02, 0.290), mat_idx=2)

    # 2) Dark metal skylight perimeter frame + 3 transverse mullions + 1 central purlin
    bm_add_box(bm, (2.98, 0.06, 0.10), (0.0, -0.57, 0.19), mat_idx=2)
    bm_add_box(bm, (2.98, 0.06, 0.10), (0.0, 0.63, 0.19), mat_idx=2)
    for sx in (-1.0, 1.0):
        bm_add_box(bm, (0.06, 1.26, 0.10), (sx * 1.45, 0.03, 0.19), mat_idx=2)
    for mx in (-0.72, 0.0, 0.72):
        bm_add_box(bm, (0.055, 1.24, 0.105), (mx, 0.03, 0.195), mat_idx=2)
    bm_add_box(bm, (2.92, 0.048, 0.095), (0.0, 0.03, 0.190), mat_idx=2)

    # 3) Recessed frosted skylight glass pane seated cleanly inside dark metal mullions (zero clipping)
    bm_add_box(bm, (2.90, 1.18, 0.022), (0.0, 0.03, 0.192), mat_idx=3)

    # 4) Dark metal tension tie-rods angling ~36 deg upward to rear wall anchor clevis plates
    #    (fascia slab = 3.60m W x 1.80m D x 0.30m H; wall tie-rod brackets rise to Z = 1.32m at wall Y = +0.90m)
    for sx in (-1.0, 1.0):
        tx = sx * 1.22
        # Rear wall mounting clevis plate bolted at Y=+0.90m, centered at Z=1.22m (top Z=1.32m)
        bm_add_box(bm, (0.14, 0.045, 0.20), (tx, 0.8775, 1.22), mat_idx=2)
        bm_add_box(bm, (0.045, 0.11, 0.09), (tx, 0.825, 1.22), mat_idx=2)
        # Forward deck anchor lug atop front stone fascia (Z: 0.275..0.345)
        bm_add_box(bm, (0.09, 0.12, 0.07), (tx, -0.58, 0.310), mat_idx=2)
        # Tension tie-rod angling ~34.5 deg upward from front lug to wall clevis
        p_wall = Vector((tx, 0.825, 1.220))
        p_front = Vector((tx, -0.58, 0.320))
        bm_add_cylinder_between(bm, p_wall, p_front, radius=0.016, segments=8, mat_idx=2)
        mid = (p_wall + p_front) * 0.5
        dir_v = (p_front - p_wall).normalized()
        bm_add_cylinder_between(bm, mid - dir_v * 0.10, mid + dir_v * 0.10, radius=0.025, segments=6, mat_idx=2)

    return finalize_bmesh_object("FacadeAptEntranceCanopy", bm, mats)


# ---------------------------------------------------------------------------
# Shared Window Materials (Daylight sky-tinted reflective glass, NO flat dark navy)
# ---------------------------------------------------------------------------
def _make_window_mats() -> list[bpy.types.Material]:
    return [
        make_mat("WinFrameWhite", (0.91, 0.91, 0.89, 1.0), metallic=0.12, roughness=0.36),  # 0: PVC/aluminum frame
        make_mat("WinSillStone", (0.80, 0.79, 0.76, 1.0), metallic=0.05, roughness=0.62),  # 1: exterior drip sill
        make_mat("WinGlassDaylight", (0.64, 0.77, 0.86, 1.0), metallic=0.32, roughness=0.07, alpha=0.68),  # 2: sky-tinted reflective glass
        make_mat("WinInteriorBlind", (0.76, 0.74, 0.69, 1.0), metallic=0.0, roughness=0.82),  # 3: bright warm daylight curtain/blind hint
        make_mat("WinHardware", (0.28, 0.30, 0.33, 1.0), metallic=0.78, roughness=0.35),  # 4: sash handle/track
    ]


# ---------------------------------------------------------------------------
# 5. Shared Window Unit: Double Sash (1.50m W x 1.35m H x 0.14m D, <= 250 tris)
# ---------------------------------------------------------------------------
def build_window_double_sash() -> bpy.types.Object:
    mats = _make_window_mats()
    bm = bmesh.new()

    # Exact bounding envelope:
    # X: -0.750 .. +0.750 (1.500m W)
    # Y: -0.070 .. +0.070 (0.140m D; front exterior faces -Y)
    # Z:  0.000 ..  1.350 (1.350m H; bottom-center pivot at Z=0)

    # Projecting exterior water-drip sill (Z: 0.000..0.045, full width 1.500m, depth 0.140m)
    bm_add_box(bm, (1.500, 0.140, 0.045), (0.0, 0.0, 0.0225), mat_idx=1)

    # Outer 4-sided PVC frame resting on sill (X: -0.72..+0.72, Z: 0.045..1.350, Y: -0.048..+0.068)
    fw = 0.062
    fd = 0.116
    fy = 0.010
    # Top head & bottom frame rail
    bm_add_box(bm, (1.440, fd, fw), (0.0, fy, 1.350 - fw * 0.5), mat_idx=0)
    bm_add_box(bm, (1.440, fd, fw), (0.0, fy, 0.045 + fw * 0.5), mat_idx=0)
    # Left & right vertical jambs
    jamb_h = 1.350 - 0.045 - 2 * fw
    jamb_cz = 0.045 + fw + jamb_h * 0.5
    bm_add_box(bm, (fw, fd, jamb_h), (-0.720 + fw * 0.5, fy, jamb_cz), mat_idx=0)
    bm_add_box(bm, (fw, fd, jamb_h), (0.720 - fw * 0.5, fy, jamb_cz), mat_idx=0)

    # Center vertical meeting-stile mullion + inner sash top/bottom rails (subtle depth offset)
    bm_add_box(bm, (0.056, 0.054, jamb_h), (0.0, 0.012, jamb_cz), mat_idx=0)
    bm_add_box(bm, (0.640, 0.036, 0.038), (-0.340, 0.026, jamb_cz + jamb_h * 0.5 - 0.019), mat_idx=0)
    bm_add_box(bm, (0.640, 0.036, 0.038), (-0.340, 0.026, jamb_cz - jamb_h * 0.5 + 0.019), mat_idx=0)
    bm_add_box(bm, (0.640, 0.036, 0.038), (0.340, -0.004, jamb_cz + jamb_h * 0.5 - 0.019), mat_idx=0)
    bm_add_box(bm, (0.640, 0.036, 0.038), (0.340, -0.004, jamb_cz - jamb_h * 0.5 + 0.019), mat_idx=0)

    # Sliding sash handle on right leaf
    bm_add_box(bm, (0.018, 0.020, 0.110), (0.045, -0.026, jamb_cz - 0.08), mat_idx=4)

    # Staggered daylight sky-tinted glass panes + warm daylight interior blind backing
    bm_add_box(bm, (0.640, 0.010, jamb_h - 0.072), (-0.340, 0.026, jamb_cz), mat_idx=2)
    bm_add_box(bm, (0.640, 0.010, jamb_h - 0.072), (0.340, -0.004, jamb_cz), mat_idx=2)
    bm_add_box(bm, (1.316, 0.010, jamb_h), (0.0, 0.062, jamb_cz), mat_idx=3)

    return finalize_bmesh_object("FacadeWinDouble", bm, mats)


# ---------------------------------------------------------------------------
# 6. Shared Window Unit: 3-Bay Sliding Sash (2.40m W x 1.50m H x 0.16m D, <= 250 tris)
# ---------------------------------------------------------------------------
def build_window_sliding_3bay() -> bpy.types.Object:
    mats = _make_window_mats()
    bm = bmesh.new()

    # Exact bounding envelope:
    # X: -1.200 .. +1.200 (2.400m W)
    # Y: -0.080 .. +0.080 (0.160m D; front exterior faces -Y)
    # Z:  0.000 ..  1.500 (1.500m H)

    # Projecting exterior water-drip sill (Z: 0.000..0.048, full 2.400m W x 0.160m D)
    bm_add_box(bm, (2.400, 0.160, 0.048), (0.0, 0.0, 0.024), mat_idx=1)

    # Outer 4-sided Korean apartment/shophouse PVC frame (W=2.34m, H=1.452m)
    fw = 0.066
    fd = 0.126
    fy = 0.012
    bm_add_box(bm, (2.340, fd, fw), (0.0, fy, 1.500 - fw * 0.5), mat_idx=0)
    bm_add_box(bm, (2.340, fd, fw), (0.0, fy, 0.048 + fw * 0.5), mat_idx=0)
    jamb_h = 1.500 - 0.048 - 2 * fw
    jamb_cz = 0.048 + fw + jamb_h * 0.5
    bm_add_box(bm, (fw, fd, jamb_h), (-1.170 + fw * 0.5, fy, jamb_cz), mat_idx=0)
    bm_add_box(bm, (fw, fd, jamb_h), (1.170 - fw * 0.5, fy, jamb_cz), mat_idx=0)

    # 2 vertical primary mullions at X = -0.56, +0.56 (authentic Korean 1:2:1 3-bay ratio!)
    for mx in (-0.560, 0.560):
        bm_add_box(bm, (0.058, 0.062, jamb_h), (mx, 0.010, jamb_cz), mat_idx=0)

    # Inner horizontal sash rails for center wide bay (slightly proud) and flanking bays (recessed)
    bm_add_box(bm, (1.062, 0.036, 0.040), (0.0, -0.006, jamb_cz + jamb_h * 0.5 - 0.020), mat_idx=0)
    bm_add_box(bm, (1.062, 0.036, 0.040), (0.0, -0.006, jamb_cz - jamb_h * 0.5 + 0.020), mat_idx=0)
    for sx in (-1.0, 1.0):
        bx = sx * 0.848
        bm_add_box(bm, (0.520, 0.034, 0.038), (bx, 0.028, jamb_cz + jamb_h * 0.5 - 0.019), mat_idx=0)
        bm_add_box(bm, (0.520, 0.034, 0.038), (bx, 0.028, jamb_cz - jamb_h * 0.5 + 0.019), mat_idx=0)
        # Sash pull handle
        bm_add_box(bm, (0.018, 0.020, 0.120), (sx * 0.610, -0.026, jamb_cz - 0.08), mat_idx=4)

    # Daylight sky-tinted reflective glass (center forward, sides recessed) + daylight blind backing
    bm_add_box(bm, (1.062, 0.010, jamb_h - 0.078), (0.0, -0.006, jamb_cz), mat_idx=2)
    bm_add_box(bm, (0.520, 0.010, jamb_h - 0.074), (-0.848, 0.028, jamb_cz), mat_idx=2)
    bm_add_box(bm, (0.520, 0.010, jamb_h - 0.074), (0.848, 0.028, jamb_cz), mat_idx=2)
    bm_add_box(bm, (2.208, 0.010, jamb_h), (0.0, 0.068, jamb_cz), mat_idx=3)

    return finalize_bmesh_object("FacadeWinSliding3", bm, mats)


# ---------------------------------------------------------------------------
# 7. Shared Window Unit: 3x2 School Classroom Ribbon (2.50m W x 1.85m H x 0.16m D, <= 250 tris)
# ---------------------------------------------------------------------------
def build_window_school_ribbon() -> bpy.types.Object:
    mats = _make_window_mats()
    bm = bmesh.new()

    # Exact bounding envelope matching School.luau (width=2.50, height=1.85, 3 cols x 2 rows):
    # X: -1.250 .. +1.250 (2.500m W)
    # Y: -0.080 .. +0.080 (0.160m D; front exterior faces -Y)
    # Z:  0.000 ..  1.850 (1.850m H)

    # Exterior white school concrete/metal sill (Z: 0.000..0.052)
    bm_add_box(bm, (2.500, 0.160, 0.052), (0.0, 0.0, 0.026), mat_idx=1)

    # Outer 4-sided crisp white school window frame (W=2.44m, H=1.798m)
    fw = 0.066
    fd = 0.128
    fy = 0.012
    bm_add_box(bm, (2.440, fd, fw), (0.0, fy, 1.850 - fw * 0.5), mat_idx=0)
    bm_add_box(bm, (2.440, fd, fw), (0.0, fy, 0.052 + fw * 0.5), mat_idx=0)
    jamb_h = 1.850 - 0.052 - 2 * fw
    jamb_cz = 0.052 + fw + jamb_h * 0.5
    bm_add_box(bm, (fw, fd, jamb_h), (-1.220 + fw * 0.5, fy, jamb_cz), mat_idx=0)
    bm_add_box(bm, (fw, fd, jamb_h), (1.220 - fw * 0.5, fy, jamb_cz), mat_idx=0)

    # Horizontal transom bar separating upper 28% awning row from lower 72% classroom panes
    transom_z = 0.052 + fw + jamb_h * 0.72
    inner_w = 2.440 - 2 * fw
    bm_add_box(bm, (inner_w, 0.088, 0.062), (0.0, 0.006, transom_z), mat_idx=0)

    # 2 full-height vertical mullions splitting into 3 equal bays (3x2 classroom grid!)
    for mx in (-inner_w / 6.0, inner_w / 6.0):
        bm_add_box(bm, (0.056, 0.072, jamb_h), (mx, 0.010, jamb_cz), mat_idx=0)

    # Subtle recessed inner sash rail on lower row + upper hopper sash rail + center handle
    low_h = (transom_z - 0.031) - (0.052 + fw)
    low_cz = 0.052 + fw + low_h * 0.5
    up_h = (1.850 - fw) - (transom_z + 0.031)
    up_cz = transom_z + 0.031 + up_h * 0.5

    # Horizontal safety bar across lower classroom panes (authentic Korean elementary school fall-guard bar!)
    bm_add_box(bm, (inner_w, 0.022, 0.024), (0.0, -0.026, 0.052 + fw + low_h * 0.34), mat_idx=0)
    # Subtle window latches
    for hx in (-inner_w / 6.0 + 0.045, inner_w / 6.0 - 0.045):
        bm_add_box(bm, (0.016, 0.018, 0.095), (hx, -0.024, low_cz - 0.06), mat_idx=4)

    # Daylight sky-tinted reflective glass (upper hopper slightly forward, lower classroom recessed) + bright classroom backing
    bm_add_box(bm, (inner_w, 0.010, up_h), (0.0, -0.004, up_cz), mat_idx=2)
    bm_add_box(bm, (inner_w, 0.010, low_h), (0.0, 0.020, low_cz), mat_idx=2)
    bm_add_box(bm, (inner_w, 0.010, jamb_h), (0.0, 0.068, jamb_cz), mat_idx=3)

    return finalize_bmesh_object("FacadeWinSchoolRibbon", bm, mats)


# ---------------------------------------------------------------------------
# Measurement, Export & Clean Studio Preview Rendering
# ---------------------------------------------------------------------------
def measure_mesh(
    obj: bpy.types.Object,
) -> tuple[int, tuple[float, float, float], tuple[float, float, float], tuple[float, float, float]]:
    mesh = obj.data
    mesh.calc_loop_triangles()
    tri_count = len(mesh.loop_triangles)
    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    bmin = (min(xs), min(ys), min(zs))
    bmax = (max(xs), max(ys), max(zs))
    dims = (bmax[0] - bmin[0], bmax[1] - bmin[1], bmax[2] - bmin[2])
    return tri_count, dims, bmin, bmax


def export_selected_glb(obj: bpy.types.Object, glb_path: Path) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )


def render_preview(
    obj: bpy.types.Object,
    png_path: Path,
    cam_elev_deg: float = 20.0,
    cam_azim_deg: float = 30.0,
    zoom_pad: float = 1.40,
    back_wall: str | None = None,
) -> None:
    scene = bpy.context.scene

    # Clean daylight studio sky world (gives stainless steel & glass natural sky reflections)
    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    if world.node_tree is None:
        world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.58, 0.65, 0.74, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    _, dims, bmin, bmax = measure_mesh(obj)
    cx = (bmin[0] + bmax[0]) * 0.5
    cy = (bmin[1] + bmax[1]) * 0.5
    cz = (bmin[2] + bmax[2]) * 0.5
    target = Vector((cx, cy, cz))
    radius = max(dims[0], dims[1], dims[2]) * 0.55

    # Mid-neutral studio floor under Z=0 for crisp contact shadows and bright-prop contrast
    floor_size = max(5.0, max(dims[0], dims[1]) * 5.0)
    bpy.ops.mesh.primitive_plane_add(size=floor_size, location=(cx, cy, -0.001))
    floor = bpy.context.active_object
    floor.name = "PreviewFloor"
    floor.data.materials.append(
        make_mat("StudioFloor", (0.44, 0.46, 0.49, 1.0), metallic=0.0, roughness=0.88)
    )

    if back_wall:
        wall_w = max(dims[0] * 2.2, 2.4)
        wall_h = max(dims[2] * 2.4, 2.2)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, bmax[1] + 0.06, wall_h * 0.5 - 0.001))
        wall = bpy.context.active_object
        wall.scale = (wall_w, 0.12, wall_h)
        bpy.ops.object.transform_apply(scale=True)
        wall_rgba = (
            (0.62, 0.28, 0.19, 1.0) if back_wall == "brick" else (0.72, 0.70, 0.66, 1.0)
        )
        wall.data.materials.append(make_mat("StudioWall", wall_rgba, metallic=0.0, roughness=0.84))

    # 3-point studio lighting: crisp daylight Sun + cool Fill + warm Rim
    bpy.ops.object.light_add(type="SUN", location=(3.0, -4.0, 5.0))
    sun = bpy.context.active_object
    sun.rotation_euler = (math.radians(46), math.radians(10), math.radians(-38))
    sun.data.energy = 3.4
    sun.data.angle = math.radians(3.5)

    bpy.ops.object.light_add(type="AREA", location=(cx + radius * 3.0, cy - radius * 2.2, cz + radius * 1.4))
    fill = bpy.context.active_object
    fill.data.energy = 70.0 * (radius ** 2 + 0.35)
    fill.data.size = radius * 2.2
    fill.data.color = (0.82, 0.90, 1.0)
    fill.rotation_euler = (target - fill.location).to_track_quat("-Z", "Y").to_euler()

    bpy.ops.object.light_add(type="AREA", location=(cx - radius * 2.5, cy + radius * 2.6, cz + radius * 2.4))
    rim = bpy.context.active_object
    rim.data.energy = 60.0 * (radius ** 2 + 0.35)
    rim.data.size = radius * 2.0
    rim.data.color = (1.0, 0.95, 0.88)
    rim.rotation_euler = (target - rim.location).to_track_quat("-Z", "Y").to_euler()

    az = math.radians(cam_azim_deg)
    el = math.radians(cam_elev_deg)
    dist = radius * 3.0 * zoom_pad
    cam_pos = target + Vector((
        dist * math.cos(el) * math.sin(az),
        -dist * math.cos(el) * math.cos(az),
        dist * math.sin(el),
    ))
    bpy.ops.object.camera_add(location=cam_pos)
    cam = bpy.context.active_object
    cam.data.lens = 50.0
    cam.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    engines = [e.identifier for e in scene.render.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 768
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(png_path)

    if hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 32
    vt_items = [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items]
    scene.view_settings.view_transform = "AgX" if "AgX" in vt_items else "Filmic"
    scene.view_settings.exposure = 0.0

    bpy.ops.render.render(write_still=True)


def main() -> None:
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        {
            "file": "ac_outdoor_unit.glb",
            "template": "FacadeAcOutdoorUnit",
            "builder": build_ac_outdoor_unit,
            "tri_cap": 800,
            "cam": (18.0, 32.0, 1.38, None),
        },
        {
            "file": "rooftop_water_tank.glb",
            "template": "FacadeRooftopWaterTank",
            "builder": build_rooftop_water_tank,
            "tri_cap": 900,
            "cam": (22.0, -32.0, 1.42, None),
        },
        {
            "file": "gas_meter_box.glb",
            "template": "FacadeGasMeterBox",
            "builder": build_gas_meter_box,
            "tri_cap": 450,
            "cam": (16.0, 26.0, 1.42, "plaster"),
        },
        {
            "file": "apt_entrance_canopy.glb",
            "template": "FacadeAptEntranceCanopy",
            "builder": build_apt_entrance_canopy,
            "tri_cap": 500,
            "cam": (20.0, -34.0, 1.38, "plaster"),
        },
        {
            "file": "window_double_sash.glb",
            "template": "FacadeWinDouble",
            "builder": build_window_double_sash,
            "tri_cap": 250,
            "cam": (12.0, 24.0, 1.36, "plaster"),
        },
        {
            "file": "window_sliding_3bay.glb",
            "template": "FacadeWinSliding3",
            "builder": build_window_sliding_3bay,
            "tri_cap": 250,
            "cam": (12.0, 24.0, 1.38, "plaster"),
        },
        {
            "file": "window_school_ribbon.glb",
            "template": "FacadeWinSchoolRibbon",
            "builder": build_window_school_ribbon,
            "tri_cap": 250,
            "cam": (12.0, 24.0, 1.38, "brick"),
        },
    ]

    summary = []
    over_budget = []
    for s in specs:
        clear_scene()
        obj = s["builder"]()
        tris, dims, bmin, bmax = measure_mesh(obj)
        glb_path = OUT_DIR / s["file"]
        export_selected_glb(obj, glb_path)
        sha = hashlib.sha256(glb_path.read_bytes()).hexdigest()
        size_bytes = glb_path.stat().st_size

        png_path = PREVIEW_DIR / f"{glb_path.stem}.png"
        elev, azim, pad, wall = s["cam"]
        render_preview(obj, png_path, cam_elev_deg=elev, cam_azim_deg=azim, zoom_pad=pad, back_wall=wall)

        rec = {
            "file": s["file"],
            "template": s["template"],
            "tris": tris,
            "tri_cap": s["tri_cap"],
            "dims_xyz_blender_m": [round(d, 4) for d in dims],
            "dims_whd_m": [round(dims[0], 4), round(dims[2], 4), round(dims[1], 4)],
            "bmin": [round(v, 4) for v in bmin],
            "bmax": [round(v, 4) for v in bmax],
            "bytes": size_bytes,
            "sha256": sha,
            "preview": str(png_path),
        }
        summary.append(rec)
        print(
            f"[facade] {s['file']} template={s['template']} "
            f"tris={tris}/{s['tri_cap']} "
            f"W={dims[0]:.3f}m H={dims[2]:.3f}m D={dims[1]:.3f}m "
            f"bytes={size_bytes} sha256={sha}"
        )
        if tris > s["tri_cap"]:
            over_budget.append(f"{s['file']}: {tris} > {s['tri_cap']}")

    (OUT_DIR / "manifest.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    if over_budget:
        raise AssertionError("Over tri budget: " + ", ".join(over_budget))
    print(f"[facade] ALL {len(summary)} MESHES EXPORTED & RENDERED SUCCESSFULLY")


if __name__ == "__main__":
    main()
