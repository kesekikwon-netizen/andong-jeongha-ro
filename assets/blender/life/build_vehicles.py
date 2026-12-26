"""Scripted Blender 5.2 generator for ordinary Korean vehicles — Pass 2 (verdict_life_4).

Automotive-grade, brand-free Korean vehicles (9 kinds) with LOD0 (6 instances) + LOD1 (1 instance):
  LOD0 (6 mesh objects):
    1. Body        — straight sills, real semicircular wheel arches, crisp shoulder crease,
                     visible door seams, bonnet shut-line, door handles, upper+lower grille,
                     bumpers, mirrors, roof rails (SUV), sliding-door track (van/shuttle/ray),
                     blank 520x110 mm Korean plates. Neutral white paintable base.
    2. Glass       — curved windshield, side windows, rear glass + slim dark pillars.
    3. Lamps       — dedicated clear headlamp + red taillamp + amber indicator lenses (lightable at night).
    4. Wheel_FL    — front-left tire + 5-spoke alloy rim (steerable & rolling, pivot at axle).
    5. Wheel_FR    — front-right tire + 5-spoke alloy rim (steerable & rolling, pivot at axle).
    6. Wheels_Rear — rear axle tires + rims joined (rolling around X axle, pivot at rear axle).
  LOD1 (1 combined mesh object):
    - Single low-poly silhouette mesh (~550-720 polys) for distant parked/moving cars.

Outputs:
  - assets/blender/life/exports/car_<kind>_lod0.glb & car_<kind>_lod1.glb + manifest.json
  - assets/blender/life/renders/vehicle_<kind>_views.png (close-up 3/4 front + 3/4 rear side-by-side)
  - assets/blender/life/renders/lineup_core_with_170cm.png & lineup_extra_with_170cm.png

Usage:
  blender --background --python assets/blender/life/build_vehicles.py -- --batch all
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

SCRIPT_DIR = Path(__file__).resolve().parent
EXPORT_DIR = SCRIPT_DIR / "exports"
RENDER_DIR = SCRIPT_DIR / "renders"

CORE_KINDS = ("compact", "sedan", "suv", "van", "porter")
EXTRA_KINDS = ("compact_box", "crossover", "shuttle", "cargo_box")

SPECS: dict[str, dict] = {
    "compact": {
        "label": "Small Hatchback (Morning/Spark class)",
        "style": "hatch",
        "L": 3.60,
        "W": 1.60,
        "H": 1.50,
        "wheel_r": 0.28,
        "wheel_w": 0.175,
        "wheel_f": -1.14,
        "wheel_r_pos": 1.16,
        "clearance": 0.16,
        "belt_z": 0.84,
        "nose_z": 0.68,
        "tumblehome": 0.82,
        "hood_end": -0.92,
        "ws_top": -0.34,
        "roof_end": 1.14,
        "rear_top": 1.56,
        "is_truck": False,
        "roof_rails": False,
        "sliding_door": False,
        "preview_rgb": (0.86, 0.87, 0.88),
    },
    "sedan": {
        "label": "Mid-size Saloon (Avante/Sonata class)",
        "style": "sedan",
        "L": 4.72,
        "W": 1.82,
        "H": 1.44,
        "wheel_r": 0.31,
        "wheel_w": 0.215,
        "wheel_f": -1.42,
        "wheel_r_pos": 1.38,
        "clearance": 0.15,
        "belt_z": 0.86,
        "nose_z": 0.68,
        "tumblehome": 0.78,
        "hood_end": -1.04,
        "ws_top": -0.22,
        "roof_end": 0.86,
        "rear_top": 1.64,
        "is_truck": False,
        "roof_rails": False,
        "sliding_door": False,
        "preview_rgb": (0.14, 0.16, 0.20),
    },
    "suv": {
        "label": "Mid-size SUV (Tucson/Sorento class)",
        "style": "suv",
        "L": 4.62,
        "W": 1.88,
        "H": 1.68,
        "wheel_r": 0.36,
        "wheel_w": 0.235,
        "wheel_f": -1.40,
        "wheel_r_pos": 1.36,
        "clearance": 0.22,
        "belt_z": 1.00,
        "nose_z": 0.90,  # upright bluff SUV front!
        "tumblehome": 0.84,
        "hood_end": -1.12,
        "ws_top": -0.44,
        "roof_end": 1.54,
        "rear_top": 2.06,
        "is_truck": False,
        "roof_rails": True,
        "sliding_door": False,
        "preview_rgb": (0.44, 0.46, 0.50),
    },
    "van": {
        "label": "Korean MPV/Minivan (Starex/Carnival class)",
        "style": "van",
        "L": 5.10,
        "W": 1.92,
        "H": 1.92,
        "wheel_r": 0.35,
        "wheel_w": 0.225,
        "wheel_f": -1.62,
        "wheel_r_pos": 1.54,
        "clearance": 0.19,
        "belt_z": 1.06,
        "nose_z": 0.98,  # tall flat Korean van front!
        "tumblehome": 0.89,
        "hood_end": -1.96,
        "ws_top": -1.24,
        "roof_end": 2.22,
        "rear_top": 2.46,
        "is_truck": False,
        "roof_rails": False,
        "sliding_door": True,
        "preview_rgb": (0.72, 0.74, 0.77),
    },
    "porter": {
        "label": "1-ton Flatbed Truck (Porter/Bongo class)",
        "style": "truck",
        "L": 4.85,
        "W": 1.74,
        "H": 1.96,
        "wheel_r": 0.34,
        "wheel_w": 0.21,
        "wheel_f": -1.52,
        "wheel_r_pos": 1.24,
        "clearance": 0.24,
        "is_truck": True,
        "box_cargo": False,
        "preview_rgb": (0.14, 0.28, 0.56),
    },
    "compact_box": {
        "label": "Tall Boxy Kei Car (Ray class)",
        "style": "van",
        "L": 3.60,
        "W": 1.60,
        "H": 1.70,
        "wheel_r": 0.28,
        "wheel_w": 0.175,
        "wheel_f": -1.18,
        "wheel_r_pos": 1.22,
        "clearance": 0.16,
        "belt_z": 0.92,
        "nose_z": 0.84,
        "tumblehome": 0.91,
        "hood_end": -1.32,
        "ws_top": -0.92,
        "roof_end": 1.54,
        "rear_top": 1.74,
        "is_truck": False,
        "roof_rails": False,
        "sliding_door": True,
        "preview_rgb": (0.80, 0.77, 0.70),
    },
    "crossover": {
        "label": "Compact Crossover / EV Hatch (Kona/Ioniq class)",
        "style": "suv",
        "L": 4.35,
        "W": 1.82,
        "H": 1.56,
        "wheel_r": 0.34,
        "wheel_w": 0.22,
        "wheel_f": -1.34,
        "wheel_r_pos": 1.32,
        "clearance": 0.18,
        "belt_z": 0.94,
        "nose_z": 0.78,
        "tumblehome": 0.81,
        "hood_end": -1.04,
        "ws_top": -0.28,
        "roof_end": 1.18,
        "rear_top": 1.88,
        "is_truck": False,
        "roof_rails": True,
        "sliding_door": False,
        "preview_rgb": (0.12, 0.20, 0.38),
    },
    "shuttle": {
        "label": "Yellow Children's Academy Van (unbranded)",
        "style": "van",
        "L": 5.20,
        "W": 1.94,
        "H": 2.04,
        "wheel_r": 0.35,
        "wheel_w": 0.225,
        "wheel_f": -1.66,
        "wheel_r_pos": 1.56,
        "clearance": 0.20,
        "belt_z": 1.08,
        "nose_z": 1.00,
        "tumblehome": 0.90,
        "hood_end": -2.02,
        "ws_top": -1.30,
        "roof_end": 2.28,
        "rear_top": 2.52,
        "is_truck": False,
        "roof_rails": False,
        "sliding_door": True,
        "preview_rgb": (0.90, 0.68, 0.10),
    },
    "cargo_box": {
        "label": "1-ton Enclosed Box Delivery Truck (Tapcha)",
        "style": "truck",
        "L": 4.90,
        "W": 1.78,
        "H": 2.30,
        "wheel_r": 0.34,
        "wheel_w": 0.21,
        "wheel_f": -1.52,
        "wheel_r_pos": 1.26,
        "clearance": 0.24,
        "is_truck": True,
        "box_cargo": True,
        "preview_rgb": (0.88, 0.89, 0.90),
    },
}


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def set_smooth(obj: bpy.types.Object, angle_deg: float = 34.0) -> None:
    mesh = obj.data
    if not isinstance(mesh, bpy.types.Mesh):
        return
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    rad = math.radians(angle_deg)
    for edge in bm.edges:
        if len(edge.link_faces) == 2:
            edge.smooth = edge.calc_face_angle(0.0) <= rad
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def apply_all_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)


def make_pbr_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    roughness: float,
    metallic: float = 0.0,
    coat: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    if nt is None:
        return mat
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.07
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def create_vehicle_materials(prefix: str, paint_rgb: tuple[float, float, float]) -> dict[str, bpy.types.Material]:
    return {
        "paint": make_pbr_mat(
            f"{prefix}_Paint", (paint_rgb[0], paint_rgb[1], paint_rgb[2], 1.0), 0.22, metallic=0.16, coat=0.80
        ),
        "trim": make_pbr_mat(f"{prefix}_Trim", (0.042, 0.045, 0.050, 1.0), 0.62, metallic=0.05),
        "seam": make_pbr_mat(f"{prefix}_Seam", (0.018, 0.020, 0.024, 1.0), 0.85, metallic=0.0),
        "grille": make_pbr_mat(f"{prefix}_Grille", (0.022, 0.025, 0.030, 1.0), 0.42, metallic=0.32),
        "plate": make_pbr_mat(f"{prefix}_Plate", (0.92, 0.92, 0.89, 1.0), 0.30, metallic=0.0),
        "chrome": make_pbr_mat(f"{prefix}_Chrome", (0.78, 0.80, 0.83, 1.0), 0.14, metallic=0.92),
        "bed": make_pbr_mat(f"{prefix}_Bed", (0.16, 0.18, 0.21, 1.0), 0.56, metallic=0.45),
        "glass": make_pbr_mat(f"{prefix}_Glass", (0.032, 0.046, 0.064, 1.0), 0.05, metallic=0.10, coat=0.95),
        "pillar": make_pbr_mat(f"{prefix}_Pillar", (0.030, 0.032, 0.036, 1.0), 0.32, metallic=0.05, coat=0.45),
        "headlamp": make_pbr_mat(f"{prefix}_Headlamp", (0.94, 0.96, 0.98, 1.0), 0.04, metallic=0.15, coat=0.98),
        "taillamp": make_pbr_mat(f"{prefix}_Taillamp", (0.68, 0.025, 0.035, 1.0), 0.08, metallic=0.05, coat=0.95),
        "amber": make_pbr_mat(f"{prefix}_Amber", (0.88, 0.46, 0.04, 1.0), 0.10, metallic=0.05, coat=0.90),
        "tire": make_pbr_mat(f"{prefix}_Tire", (0.035, 0.036, 0.040, 1.0), 0.82, metallic=0.0),
        "rim": make_pbr_mat(f"{prefix}_Rim", (0.72, 0.74, 0.77, 1.0), 0.18, metallic=0.88),
    }


def assign_mat_index(mesh: bpy.types.Mesh, mats: list[bpy.types.Material]) -> None:
    mesh.materials.clear()
    for m in mats:
        mesh.materials.append(m)


def add_box_to_bm(
    bm: bmesh.types.BMesh,
    size: tuple[float, float, float],
    center: tuple[float, float, float],
    mat_idx: int,
    rot_x_deg: float = 0.0,
    rot_y_deg: float = 0.0,
    rot_z_deg: float = 0.0,
    bevel: float = 0.0,
) -> None:
    res = bmesh.ops.create_cube(bm, size=1.0)
    verts = res["verts"]
    xf = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(math.radians(rot_z_deg), 4, "Z")
        @ Matrix.Rotation(math.radians(rot_y_deg), 4, "Y")
        @ Matrix.Rotation(math.radians(rot_x_deg), 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    for v in verts:
        v.co = xf @ v.co
    vset = set(verts)
    new_faces = [f for f in bm.faces if all(v in vset for v in f.verts)]
    for f in new_faces:
        f.material_index = mat_idx
    if bevel > 0:
        edges = list({e for f in new_faces for e in f.edges})
        bev = bmesh.ops.bevel(
            bm,
            geom=edges,
            offset=bevel,
            segments=2,
            affect="EDGES",
            clamp_overlap=True,
        )
        for f in bev.get("faces", []):
            f.material_index = mat_idx


def add_beam(
    bm: bmesh.types.BMesh,
    p0: Vector,
    p1: Vector,
    thick_x: float,
    thick_y: float,
    mat_idx: int,
) -> None:
    mid = 0.5 * (p0 + p1)
    vec = p1 - p0
    length = vec.length
    if length < 0.03:
        return
    res = bmesh.ops.create_cube(bm, size=1.0)
    vset = set(res["verts"])
    quat = vec.normalized().to_track_quat("Z", "X")
    xf = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ Matrix.Diagonal((thick_x, thick_y, length, 1.0))
    for v in res["verts"]:
        v.co = xf @ v.co
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx


def add_wheel_arch_lip(
    bm: bmesh.types.BMesh,
    hw: float,
    wy: float,
    rr: float,
    cl: float,
    mat_idx: int,
    thickness: float = 0.045,
) -> None:
    """Adds crisp semicircular wheel arch flare lip on both sides + dark wheel well housing."""
    arch_r = rr + 0.055
    steps = 10
    for sx in (-1.0, 1.0):
        prev_pt: Vector | None = None
        for i in range(steps + 1):
            ang = math.pi * (i / steps)  # 0 (rear of arch) -> pi (front of arch)
            y = wy - math.cos(ang) * arch_r
            z = max(cl, rr + math.sin(ang) * arch_r)
            cur_pt = Vector((sx * (hw + 0.006), y, z))
            if prev_pt is not None:
                add_beam(bm, prev_pt, cur_pt, 0.035, thickness, mat_idx)
            prev_pt = cur_pt


# ---------------------------------------------------------------------------
# Sculpted wheel mesh (rounded tire profile + recessed 5-spoke alloy rim)
# ---------------------------------------------------------------------------
def build_wheel_bmesh(
    bm: bmesh.types.BMesh,
    radius: float,
    width: float,
    offset: Vector,
    is_right: bool,
    lod_far: bool = False,
) -> None:
    segs = 12 if lod_far else 24
    hw = width * 0.5
    rim_r = radius * 0.62
    tread_r = radius
    shoulder_r = radius * 0.955
    shoulder_w = hw * 0.82

    profile = [
        (-hw * 0.90, rim_r),
        (-hw, radius * 0.78),
        (-shoulder_w, shoulder_r),
        (-hw * 0.54, tread_r),
        (hw * 0.54, tread_r),
        (shoulder_w, shoulder_r),
        (hw, radius * 0.78),
        (hw * 0.90, rim_r),
    ]

    rings = []
    for x_off, r in profile:
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            ring.append(bm.verts.new(offset + Vector((x_off, math.cos(ang) * r, math.sin(ang) * r))))
        rings.append(ring)

    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])).material_index = 0

    outer_sign = 1.0 if is_right else -1.0
    dish_x = outer_sign * hw * 0.60
    hub_x = outer_sign * hw * 0.84
    inner_x = -outer_sign * hw * 0.55

    outer_ring = rings[-1] if is_right else rings[0]
    inner_ring = rings[0] if is_right else rings[-1]

    dish_ring = []
    hub_ring = []
    for s in range(segs):
        ang = 2.0 * math.pi * s / segs
        dish_ring.append(
            bm.verts.new(offset + Vector((dish_x, math.cos(ang) * (rim_r * 0.80), math.sin(ang) * (rim_r * 0.80))))
        )
        hub_ring.append(
            bm.verts.new(offset + Vector((hub_x, math.cos(ang) * (rim_r * 0.28), math.sin(ang) * (rim_r * 0.28))))
        )

    for s in range(segs):
        sn = (s + 1) % segs
        va = (outer_ring[s], outer_ring[sn], dish_ring[sn], dish_ring[s])
        vb = (dish_ring[s], dish_ring[sn], hub_ring[sn], hub_ring[s])
        if not is_right:
            va = tuple(reversed(va))
            vb = tuple(reversed(vb))
        bm.faces.new(va).material_index = 1
        bm.faces.new(vb).material_index = 0  # dark brake-rotor backing behind alloy spokes!

    bm.faces.new(hub_ring if is_right else list(reversed(hub_ring))).material_index = 1
    back_center = bm.verts.new(offset + Vector((inner_x, 0.0, 0.0)))
    for s in range(segs):
        sn = (s + 1) % segs
        fv = (inner_ring[sn], inner_ring[s], back_center) if is_right else (inner_ring[s], inner_ring[sn], back_center)
        bm.faces.new(fv).material_index = 0

    if not lod_far:
        for sp in range(5):
            ang = 2.0 * math.pi * sp / 5.0
            sp_w = rim_r * 0.16
            sp_thick = hw * 0.18
            m_rot = Matrix.Rotation(ang, 4, "X")
            r_mid = rim_r * 0.56
            center = offset + Vector((outer_sign * hw * 0.80, math.cos(ang) * r_mid, math.sin(ang) * r_mid))
            res = bmesh.ops.create_cube(bm, size=1.0)
            vset = set(res["verts"])
            for v in res["verts"]:
                v.co.x *= sp_thick
                v.co.y *= rim_r * 0.66
                v.co.z *= sp_w
                v.co = (m_rot @ v.co) + center
            for f in bm.faces:
                if all(v in vset for v in f.verts):
                    f.material_index = 1


def build_wheel_object(
    name: str,
    radius: float,
    width: float,
    location: Vector,
    mats: dict[str, bpy.types.Material],
    is_right: bool,
    lod_far: bool = False,
) -> bpy.types.Object:
    bm = bmesh.new()
    build_wheel_bmesh(bm, radius, width, Vector((0, 0, 0)), is_right, lod_far)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    assign_mat_index(mesh, [mats["tire"], mats["rim"]])
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    bpy.context.collection.objects.link(obj)
    set_smooth(obj, 42.0)
    return obj


def build_rear_axle_object(
    name: str,
    radius: float,
    width: float,
    wx: float,
    wy: float,
    mats: dict[str, bpy.types.Material],
    lod_far: bool = False,
) -> bpy.types.Object:
    """Rear left + rear right wheels joined on one axle object (pivot at (0, wy, radius))."""
    bm = bmesh.new()
    build_wheel_bmesh(bm, radius, width, Vector((-wx, 0.0, 0.0)), False, lod_far)
    build_wheel_bmesh(bm, radius, width, Vector((wx, 0.0, 0.0)), True, lod_far)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    assign_mat_index(mesh, [mats["tire"], mats["rim"]])
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector((0.0, wy, radius))
    bpy.context.collection.objects.link(obj)
    set_smooth(obj, 42.0)
    return obj


# ---------------------------------------------------------------------------
# Pass 2 Sculpted Passenger Vehicle (straight sills, crisp shoulder crease,
# real wheel arches, door seams, handles, bonnet edge, distinct class noses,
# separate Glass with slim dark pillars, separate Lamps surface!)
# ---------------------------------------------------------------------------
def build_passenger_vehicle(
    kind: str,
    spec: dict,
    mats: dict[str, bpy.types.Material],
    lod_far: bool = False,
) -> tuple[bpy.types.Object, bpy.types.Object, bpy.types.Object]:
    L: float = spec["L"]
    W: float = spec["W"]
    H: float = spec["H"]
    cl: float = spec["clearance"]
    belt: float = spec["belt_z"]
    nose_z: float = spec["nose_z"]
    tumble: float = spec["tumblehome"]
    hood_y: float = spec["hood_end"]
    ws_top_y: float = spec["ws_top"]
    roof_end_y: float = spec["roof_end"]
    rear_top_y: float = spec["rear_top"]
    wf: float = spec["wheel_f"]
    wr: float = spec["wheel_r_pos"]
    rr: float = spec["wheel_r"]
    style: str = spec["style"]
    has_rails: bool = spec.get("roof_rails", False)
    has_sliding: bool = spec.get("sliding_door", False)

    hw = W * 0.5
    hy = L * 0.5
    arch_r = rr + 0.055

    # Body material slots: 0=paint, 1=trim, 2=seam, 3=grille, 4=plate, 5=chrome, 6=bed
    body_mats = [
        mats["paint"],
        mats["trim"],
        mats["seam"],
        mats["grille"],
        mats["plate"],
        mats["chrome"],
        mats["bed"],
    ]

    def width_taper(y: float) -> float:
        # Flat straight door flanks between wheels; clean automotive taper only at front/rear bumpers!
        if style == "van":
            if y < -hy + 0.35:
                t = (-hy + 0.35 - y) / 0.35
                return 1.0 - 0.08 * (t * t)
            if y > hy - 0.25:
                t = (y - (hy - 0.25)) / 0.25
                return 1.0 - 0.05 * (t * t)
            return 1.0
        if y < wf - 0.15:
            t = (wf - 0.15 - y) / max(0.2, (wf - 0.15) - (-hy))
            return 1.0 - (0.09 if style == "suv" else 0.13) * (t * t)
        if y > wr + 0.15:
            t = (y - (wr + 0.15)) / max(0.2, hy - (wr + 0.15))
            return 1.0 - (0.07 if style == "suv" else 0.11) * (t * t)
        return 1.0

    def lower_top_z(y: float) -> float:
        # Distinct front nose profile per class (upright bluff for van/SUV, sleek sloped for sedan/hatch)
        nose_chamfer = 0.08 if style in ("van", "suv") else 0.14
        if y <= -hy + nose_chamfer:
            t = (y + hy) / nose_chamfer
            base_nose = cl + (0.48 if style in ("van", "suv") else 0.30)
            return base_nose + (nose_z - base_nose) * t
        if y <= hood_y:
            t = (y - (-hy + nose_chamfer)) / max(0.05, hood_y - (-hy + nose_chamfer))
            return nose_z + (belt + 0.02 - nose_z) * (t**0.72)
        if y <= hy - 0.10:
            return belt + 0.02
        t = (y - (hy - 0.10)) / 0.10
        return belt + 0.02 - (0.04 if style == "van" else 0.08) * t

    def cabin_roof_z(y: float) -> tuple[float, float]:
        if y <= ws_top_y:
            t = (y - hood_y) / max(0.05, ws_top_y - hood_y)
            return (belt + 0.02 + (H - belt - 0.02) * t, 0.94 - (0.94 - tumble) * t)
        if y <= roof_end_y:
            mid = 0.5 * (ws_top_y + roof_end_y)
            span = max(0.2, 0.5 * (roof_end_y - ws_top_y))
            crown = 0.022 * max(0.0, 1.0 - ((y - mid) / span) ** 2)
            return (H + crown, tumble)
        t = (y - roof_end_y) / max(0.05, rear_top_y - roof_end_y)
        return (H - (H - (belt + 0.02)) * t, tumble + (0.93 - tumble) * t)

    def wheel_arch_z(y: float) -> float:
        # Strictly flat sill = cl everywhere outside wheel arches; semicircular cutout only inside arch!
        z_cut = cl
        for wy in (wf, wr):
            dy = abs(y - wy)
            if dy < arch_r:
                arc = math.sqrt(max(0.0, arch_r * arch_r - dy * dy))
                z_cut = max(z_cut, rr + arc)
        return z_cut

    # Build clean precision longitudinal stations (NO blobby Subsurf on flanks!)
    arch_angles = [0.0, 0.22, 0.50, 0.78, 1.0]
    raw_ys = [
        -hy,
        -hy + (0.08 if style in ("van", "suv") else 0.14),
        -hy + 0.28,
        hood_y,
        0.0,
        rear_top_y,
        hy - 0.20,
        hy - 0.09,
        hy,
    ]
    for wy in (wf, wr):
        raw_ys.extend([wy - arch_r - 0.02, wy + arch_r + 0.02])
        for u in arch_angles:
            raw_ys.append(wy - math.cos(u * math.pi) * arch_r)
    raw_ys = sorted(raw_ys)
    ys: list[float] = []
    for y in raw_ys:
        if -hy - 1e-4 <= y <= hy + 1e-4:
            if not ys or abs(y - ys[-1]) > 0.025:
                ys.append(max(-hy, min(hy, y)))

    bm = bmesh.new()
    rings = []
    for y in ys:
        z_top = lower_top_z(y)
        plan = width_taper(y)
        z_sill = wheel_arch_z(y) if not lod_far else cl
        in_arch = z_sill > cl + 0.02

        # Crisp automotive cross-section: flat rocker sill -> taut lower door -> crisp shoulder crease -> beltline
        z_rocker = max(z_sill, cl + 0.14)
        z_crease = min(z_top - 0.07, max(z_rocker + 0.12, cl + (z_top - cl) * 0.74))
        w_sill = hw * plan * (0.86 if in_arch else 0.935)
        w_door = hw * plan * 0.985
        w_crease = hw * plan * 1.00  # crisp character shoulder line proud by 1.5 cm!
        w_belt = hw * plan * 0.955
        w_inner = hw * plan * 0.78

        pts = [
            (-w_sill * 0.85, y, cl),         # 0 underbody left
            (-w_sill, y, z_sill),            # 1 sill / wheel arch cutout left
            (-w_door, y, z_rocker),          # 2 lower door left
            (-w_crease, y, z_crease),        # 3 crisp shoulder crease left
            (-w_belt, y, z_top - 0.025),     # 4 beltline left
            (-w_inner, y, z_top),            # 5 hood/deck crown left
            (w_inner, y, z_top),             # 6 hood/deck crown right
            (w_belt, y, z_top - 0.025),      # 7 beltline right
            (w_crease, y, z_crease),         # 8 crisp shoulder crease right
            (w_door, y, z_rocker),           # 9 lower door right
            (w_sill, y, z_sill),             # 10 sill / wheel arch cutout right
            (w_sill * 0.85, y, cl),          # 11 underbody right
        ]
        rings.append([bm.verts.new(p) for p in pts])

    nr = len(rings[0])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for k in range(nr):
            kn = (k + 1) % nr
            f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
            # Rocker sill trim (dark on SUV/crossover, body color on sedan) + underbody dark
            if k in (0, 10, 11):
                f.material_index = 1
            elif style == "suv" and k in (1, 9):
                f.material_index = 1
            else:
                f.material_index = 0
    bm.faces.new(list(reversed(rings[0]))).material_index = 0
    bm.faces.new(rings[-1]).material_index = 0

    # Roof panel (clean painted sheet) + rear C/D-pillars (body color)
    roof_len = max(0.35, roof_end_y - ws_top_y)
    roof_cy = 0.5 * (ws_top_y + roof_end_y)
    roof_w = W * tumble
    add_box_to_bm(bm, (roof_w, roof_len + 0.06, 0.055), (0.0, roof_cy, H - 0.008), 0, bevel=0.018)

    # C-pillars (body-colored rear pillars) + slim roof-edge rails
    for sx in (-1.0, 1.0):
        add_beam(
            bm,
            Vector((sx * hw * 0.93, rear_top_y - 0.02, belt + 0.02)),
            Vector((sx * hw * (tumble + 0.004), roof_end_y - 0.02, H - 0.015)),
            0.055,
            0.12 if style == "van" else 0.14,
            0,
        )
        # Roof side cantrail above doors
        add_beam(
            bm,
            Vector((sx * hw * tumble, ws_top_y + 0.02, H - 0.015)),
            Vector((sx * hw * tumble, roof_end_y - 0.02, H - 0.015)),
            0.05,
            0.045,
            0,
        )

    # SUV roof rails (verdict_life_4!)
    if has_rails and not lod_far:
        rail_y0 = ws_top_y + 0.18
        rail_y1 = roof_end_y - 0.12
        rail_cy = 0.5 * (rail_y0 + rail_y1)
        rail_l = max(0.6, rail_y1 - rail_y0)
        for sx in (-1.0, 1.0):
            rx = sx * (roof_w * 0.44)
            add_box_to_bm(bm, (0.04, rail_l, 0.04), (rx, rail_cy, H + 0.055), 5, bevel=0.008)
            for py in (rail_y0 + 0.06, rail_cy, rail_y1 - 0.06):
                add_box_to_bm(bm, (0.045, 0.08, 0.05), (rx, py, H + 0.025), 1)

    # LOD0 crisp automotive details (wheel arch lips, grilles, bumpers, seams, handles, mirrors, plates)
    if not lod_far:
        # Wheel arch fender lips (dark cladding on SUV, body trim on others) + dark wheel wells
        arch_mat = 1 if style == "suv" else 2
        for wy in (wf, wr):
            add_wheel_arch_lip(bm, hw * 0.985, wy, rr, cl, arch_mat, thickness=0.048 if style == "suv" else 0.028)
            add_box_to_bm(bm, (W * 0.84, rr * 1.85, rr * 1.10), (0.0, wy, rr + 0.12), 1)

        # Front upper grille + horizontal grille slats + lower air dam grille + chrome bar
        g_h = 0.26 if style in ("van", "suv") else 0.18
        g_z = (cl + 0.44) if style in ("van", "suv") else (cl + 0.34)
        g_w = W * (0.58 if style in ("van", "suv") else 0.48)
        add_box_to_bm(bm, (g_w, 0.06, g_h), (0.0, -hy + 0.025, g_z), 3, bevel=0.015)
        # Chrome grille accent bars
        add_box_to_bm(bm, (g_w * 0.96, 0.072, 0.022), (0.0, -hy + 0.015, g_z + g_h * 0.34), 5)
        if style in ("van", "suv"):
            add_box_to_bm(bm, (g_w * 0.90, 0.070, 0.018), (0.0, -hy + 0.015, g_z), 5)
        # Lower bumper intake grille
        add_box_to_bm(bm, (W * 0.64, 0.07, 0.11), (0.0, -hy + 0.02, cl + 0.13), 3, bevel=0.012)
        if style == "suv":
            # Front & rear silver skid-plate scuff guards
            add_box_to_bm(bm, (W * 0.56, 0.08, 0.07), (0.0, -hy + 0.015, cl + 0.06), 5)
            add_box_to_bm(bm, (W * 0.58, 0.08, 0.08), (0.0, hy - 0.015, cl + 0.08), 5)

        # Rear bumper diffuser & bumper seam
        add_box_to_bm(bm, (W * 0.80, 0.08, 0.13), (0.0, hy - 0.02, cl + 0.12), 1, bevel=0.015)

        # Visible panel seams: bonnet shut-line, front/rear door vertical seams, B-pillar seam, trunk/tailgate seam!
        seam_t = 0.012
        # Bonnet front edge & side shut-lines
        bonnet_y0 = -hy + (0.16 if style in ("van", "suv") else 0.22)
        add_box_to_bm(bm, (W * 0.76, seam_t, seam_t), (0.0, bonnet_y0, lower_top_z(bonnet_y0) + 0.004), 2)
        for sx in (-1.0, 1.0):
            # Bonnet side seams
            add_beam(
                bm,
                Vector((sx * hw * 0.76, bonnet_y0, lower_top_z(bonnet_y0) + 0.004)),
                Vector((sx * hw * 0.82, hood_y, belt + 0.025)),
                seam_t,
                seam_t,
                2,
            )
            # Front door front seam (A-pillar base down to sill)
            y_fdoor = hood_y + 0.04
            add_box_to_bm(bm, (seam_t, seam_t, belt - cl - 0.06), (sx * (hw + 0.001), y_fdoor, 0.5 * (belt + cl)), 2)
            # B-pillar center door seam
            y_bdoor = 0.5 * (ws_top_y + roof_end_y) - (0.28 if style == "van" else 0.06)
            add_box_to_bm(bm, (seam_t, seam_t, belt - cl - 0.06), (sx * (hw + 0.001), y_bdoor, 0.5 * (belt + cl)), 2)
            # Rear door rear seam (in front of rear wheel arch)
            y_rdoor = wr - arch_r - 0.06
            add_box_to_bm(bm, (seam_t, seam_t, belt - cl - 0.08), (sx * (hw + 0.001), y_rdoor, 0.5 * (belt + cl)), 2)
            # Lower door rocker shut-line (horizontal dark line just above sill)
            door_span = max(0.8, y_rdoor - y_fdoor)
            add_box_to_bm(bm, (seam_t, door_span, seam_t), (sx * (hw * 0.965), 0.5 * (y_fdoor + y_rdoor), cl + 0.14), 2)

            # Exterior door handles (front + rear doors!)
            hz = belt - 0.10
            add_box_to_bm(bm, (0.032, 0.15, 0.038), (sx * (hw + 0.010), y_bdoor - 0.18, hz), 5 if style == "sedan" else 1, bevel=0.008)
            h_rear_y = (y_bdoor + 0.22) if has_sliding else (y_rdoor - 0.22)
            add_box_to_bm(bm, (0.032, 0.15, 0.038), (sx * (hw + 0.010), h_rear_y, hz), 5 if style == "sedan" else 1, bevel=0.008)

            # Korean van/Ray sliding-door horizontal rail track along rear quarter panel!
            if has_sliding:
                track_y0 = y_rdoor + 0.02
                track_y1 = hy - 0.22
                add_box_to_bm(
                    bm,
                    (0.016, max(0.3, track_y1 - track_y0), 0.026),
                    (sx * (hw + 0.001), 0.5 * (track_y0 + track_y1), belt - 0.08),
                    2,
                )

            # Side mirrors mounted cleanly on front door corner
            add_box_to_bm(bm, (0.16, 0.10, 0.09), (sx * (hw + 0.06), hood_y + 0.22, belt + 0.09), 0, bevel=0.02)
            add_box_to_bm(bm, (0.09, 0.04, 0.045), (sx * (hw - 0.02), hood_y + 0.21, belt + 0.055), 1)

        # Rear tailgate / trunk lid shut-line
        add_box_to_bm(bm, (W * 0.72, seam_t, seam_t), (0.0, hy - 0.005, cl + 0.30), 2)
        for sx in (-1.0, 1.0):
            add_box_to_bm(bm, (seam_t, seam_t, belt - cl - 0.32), (sx * hw * 0.72, hy - 0.005, 0.5 * (belt + cl + 0.30)), 2)

        # Blank Korean long white license plates (520 x 110 mm, zero characters)
        add_box_to_bm(bm, (0.52, 0.025, 0.11), (0.0, -hy - 0.006, cl + 0.23), 4)
        add_box_to_bm(bm, (0.52, 0.025, 0.11), (0.0, hy + 0.006, cl + 0.42), 4)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    body_mesh = bpy.data.meshes.new(f"{kind}_Body_Mesh")
    assign_mat_index(body_mesh, body_mats)
    bm.to_mesh(body_mesh)
    bm.free()
    body_obj = bpy.data.objects.new("Body", body_mesh)
    bpy.context.collection.objects.link(body_obj)
    set_smooth(body_obj, 34.0)

    # 2) Separate Glass + slim dark A/B pillars (material slots: 0=glass, 1=pillar)
    bm_g = bmesh.new()
    g_ys = [hood_y + 0.015, ws_top_y + 0.015, roof_end_y - 0.015, rear_top_y - 0.015]
    g_rings = []
    for i, y in enumerate(g_ys):
        z_top, w_top_f = cabin_roof_z(y)
        plan = width_taper(y)
        w_b = hw * plan * 0.925
        w_t = hw * plan * (w_top_f - 0.010)
        z_b = belt + 0.01
        z_t = max(z_b + 0.10, z_top - 0.022)
        if i == 0:
            z_t = z_b + 0.04
        elif i == 3:
            z_t = z_b + 0.045
        g_rings.append(
            [
                bm_g.verts.new((-w_b, y, z_b)),
                bm_g.verts.new((-w_t, y, z_t)),
                bm_g.verts.new((w_t, y, z_t)),
                bm_g.verts.new((w_b, y, z_b)),
            ]
        )
    for ri in range(len(g_rings) - 1):
        r0, r1 = g_rings[ri], g_rings[ri + 1]
        for k in range(3):
            bm_g.faces.new((r0[k], r0[k + 1], r1[k + 1], r1[k])).material_index = 0
    bm_g.faces.new(list(reversed(g_rings[0]))).material_index = 0
    bm_g.faces.new(g_rings[-1]).material_index = 0

    # Slim dark windscreen A-pillars & flush dark B-pillars (verdict_life_4!)
    for sx in (-1.0, 1.0):
        add_beam(
            bm_g,
            Vector((sx * hw * 0.935, hood_y + 0.01, belt + 0.01)),
            Vector((sx * hw * (tumble + 0.002), ws_top_y + 0.01, H - 0.015)),
            0.042,
            0.048,
            1,
        )
        by = 0.5 * (ws_top_y + roof_end_y) - (0.28 if style == "van" else 0.06)
        add_beam(
            bm_g,
            Vector((sx * hw * 0.935, by, belt + 0.01)),
            Vector((sx * hw * (tumble + 0.002), by, H - 0.015)),
            0.036,
            0.065,
            1,
        )

    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    glass_mesh = bpy.data.meshes.new(f"{kind}_Glass_Mesh")
    assign_mat_index(glass_mesh, [mats["glass"], mats["pillar"]])
    bm_g.to_mesh(glass_mesh)
    bm_g.free()
    glass_obj = bpy.data.objects.new("Glass", glass_mesh)
    bpy.context.collection.objects.link(glass_obj)
    set_smooth(glass_obj, 38.0)

    # 3) Separate Lamps mesh (clear headlamps + red taillamps + amber turn corners — flush inside fenders!)
    bm_l = bmesh.new()
    # Slots: 0=headlamp, 1=taillamp, 2=amber
    hl_z = nose_z - (0.14 if style in ("van", "suv") else 0.09)
    tl_z = belt - 0.10
    front_taper = width_taper(-hy + 0.10)
    rear_taper = width_taper(hy - 0.10)
    for sx in (-1.0, 1.0):
        # Clear flush headlamps
        add_box_to_bm(
            bm_l,
            (0.32, 0.12, 0.11 if style in ("van", "suv") else 0.095),
            (sx * (hw * front_taper * 0.68), -hy + 0.09, hl_z),
            0,
            rot_z_deg=sx * (-8.0 if style in ("van", "suv") else -12.0),
            bevel=0.015,
        )
        # Front amber turn corner (tucked flush)
        add_box_to_bm(
            bm_l,
            (0.07, 0.09, 0.065),
            (sx * (hw * front_taper * 0.85), -hy + 0.15, hl_z - 0.01),
            2,
            bevel=0.01,
        )
        # Rear red taillamp clusters (vertical on Korean vans, flush horizontal on sedan/SUV/hatch)
        if style == "van":
            add_box_to_bm(
                bm_l,
                (0.14, 0.09, 0.42),
                (sx * (hw * rear_taper * 0.84), hy - 0.04, belt - 0.14),
                1,
                bevel=0.014,
            )
            add_box_to_bm(
                bm_l,
                (0.13, 0.095, 0.08),
                (sx * (hw * rear_taper * 0.84), hy - 0.035, belt - 0.31),
                2,
                bevel=0.01,
            )
        else:
            add_box_to_bm(
                bm_l,
                (0.36, 0.10, 0.11),
                (sx * (hw * rear_taper * 0.66), hy - 0.06, tl_z),
                1,
                rot_z_deg=sx * 7.0,
                bevel=0.015,
            )
            add_box_to_bm(
                bm_l,
                (0.08, 0.09, 0.055),
                (sx * (hw * rear_taper * 0.83), hy - 0.11, tl_z - 0.015),
                2,
                bevel=0.01,
            )
    # Center high-mounted stop lamp (CHMSL) on rear glass top
    add_box_to_bm(bm_l, (0.34, 0.04, 0.04), (0.0, roof_end_y + 0.06, H - 0.04), 1)

    bmesh.ops.recalc_face_normals(bm_l, faces=bm_l.faces)
    lamp_mesh = bpy.data.meshes.new(f"{kind}_Lamps_Mesh")
    assign_mat_index(lamp_mesh, [mats["headlamp"], mats["taillamp"], mats["amber"]])
    bm_l.to_mesh(lamp_mesh)
    bm_l.free()
    lamp_obj = bpy.data.objects.new("Lamps", lamp_mesh)
    bpy.context.collection.objects.link(lamp_obj)
    set_smooth(lamp_obj, 40.0)

    return body_obj, glass_obj, lamp_obj


# ---------------------------------------------------------------------------
# Pass 2 Sculpted 1-ton Korean Truck (Porter flatbed / Cargo box)
# ---------------------------------------------------------------------------
def build_truck_vehicle(
    kind: str,
    spec: dict,
    mats: dict[str, bpy.types.Material],
    lod_far: bool = False,
) -> tuple[bpy.types.Object, bpy.types.Object, bpy.types.Object]:
    L: float = spec["L"]
    W: float = spec["W"]
    H: float = spec["H"]
    cl: float = spec["clearance"]
    box_cargo: bool = spec.get("box_cargo", False)
    hw = W * 0.5
    hy = L * 0.5
    cab_len = 1.66
    cab_y0 = -hy
    cab_y1 = cab_y0 + cab_len
    bed_y0 = cab_y1 + 0.08
    bed_y1 = hy
    cab_h = 1.94

    body_mats = [
        mats["paint"],
        mats["trim"],
        mats["seam"],
        mats["grille"],
        mats["plate"],
        mats["chrome"],
        mats["bed"],
    ]

    bm = bmesh.new()
    cab_stations = [
        (cab_y0, cl + 0.14, 1.08, 0.92, 0.86),
        (cab_y0 + 0.16, cl + 0.12, 1.26, 0.98, 0.90),
        (cab_y0 + 0.44, cl + 0.12, cab_h - 0.02, 0.99, 0.88),
        (cab_y1 - 0.08, cl + 0.12, cab_h, 0.99, 0.88),
        (cab_y1, cl + 0.14, cab_h - 0.03, 0.97, 0.86),
    ]
    rings = []
    for y, zb, zt, wm, wt in cab_stations:
        zm = zb + (zt - zb) * 0.46
        pts = [
            (-hw * wm * 0.92, y, zb),
            (-hw * wm, y, zm),
            (-hw * wt, y, zt - 0.04),
            (0.0, y, zt),
            (hw * wt, y, zt - 0.04),
            (hw * wm, y, zm),
            (hw * wm * 0.92, y, zb),
        ]
        rings.append([bm.verts.new(p) for p in pts])
    nr = len(rings[0])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for k in range(nr):
            kn = (k + 1) % nr
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k])).material_index = 1 if k == nr - 1 else 0
    bm.faces.new(list(reversed(rings[0]))).material_index = 0
    bm.faces.new(rings[-1]).material_index = 0

    add_box_to_bm(bm, (W * 0.68, L * 0.84, 0.22), (0.0, 0.16, cl + 0.24), 1)
    bed_len = bed_y1 - bed_y0
    bed_cy = 0.5 * (bed_y0 + bed_y1)
    if box_cargo:
        box_h = H - (cl + 0.42)
        add_box_to_bm(bm, (W + 0.04, bed_len, box_h), (0.0, bed_cy, cl + 0.42 + box_h * 0.5), 4, bevel=0.025)
        add_box_to_bm(bm, (W + 0.07, bed_len + 0.02, 0.08), (0.0, bed_cy, H - 0.04), 5)
        add_box_to_bm(bm, (W + 0.07, bed_len + 0.02, 0.10), (0.0, bed_cy, cl + 0.44), 1)
        if not lod_far:
            # Rear double cargo door seam + twin vertical stainless lock rods
            add_box_to_bm(bm, (0.015, 0.02, box_h - 0.12), (0.0, bed_y1 + 0.01, cl + 0.42 + box_h * 0.5), 2)
            for sx in (-0.12, 0.12):
                add_box_to_bm(bm, (0.025, 0.03, box_h - 0.22), (sx, bed_y1 + 0.025, cl + 0.42 + box_h * 0.5), 5)
    else:
        deck_z = cl + 0.48
        add_box_to_bm(bm, (W + 0.02, bed_len, 0.14), (0.0, bed_cy, deck_z), 6, bevel=0.015)
        side_h = 0.42
        for sx in (-1.0, 1.0):
            add_box_to_bm(
                bm, (0.06, bed_len, side_h), (sx * (hw - 0.02), bed_cy, deck_z + 0.07 + side_h * 0.5), 0, bevel=0.01
            )
            if not lod_far:
                # Stamped horizontal rib & hinge latches on drop-sides
                add_box_to_bm(bm, (0.075, bed_len - 0.12, 0.025), (sx * (hw - 0.02), bed_cy, deck_z + 0.28), 2)
        add_box_to_bm(
            bm, (W + 0.02, 0.06, side_h), (0.0, bed_y1 - 0.03, deck_z + 0.07 + side_h * 0.5), 0, bevel=0.01
        )
        add_box_to_bm(
            bm,
            (W + 0.02, 0.06, side_h + 0.62),
            (0.0, bed_y0 + 0.03, deck_z + 0.07 + (side_h + 0.62) * 0.5),
            0,
            bevel=0.01,
        )

    if not lod_far:
        add_box_to_bm(bm, (W * 0.98, 0.18, 0.24), (0.0, cab_y0 + 0.02, cl + 0.22), 1, bevel=0.022)
        add_box_to_bm(bm, (W * 0.58, 0.08, 0.24), (0.0, cab_y0 + 0.02, cl + 0.58), 3, bevel=0.015)
        add_box_to_bm(bm, (W * 0.54, 0.09, 0.025), (0.0, cab_y0 + 0.01, cl + 0.66), 5)
        for sx in (-1.0, 1.0):
            add_box_to_bm(bm, (0.11, 0.07, 0.24), (sx * (hw + 0.06), cab_y0 + 0.24, 1.48), 1, bevel=0.015)
            add_box_to_bm(bm, (0.10, 0.04, 0.04), (sx * (hw - 0.01), cab_y0 + 0.24, 1.48), 1)
            # Cab door seam & vertical truck door handle
            add_box_to_bm(bm, (0.014, 0.014, 1.32), (sx * (hw + 0.002), cab_y1 - 0.14, 1.12), 2)
            add_box_to_bm(bm, (0.032, 0.05, 0.14), (sx * (hw + 0.01), cab_y1 - 0.24, 1.05), 1, bevel=0.008)
            # Rear mudflaps
            add_box_to_bm(bm, (0.26, 0.025, 0.28), (sx * (hw - 0.18), spec["wheel_r_pos"] + 0.42, cl + 0.08), 1)
        add_box_to_bm(bm, (0.52, 0.025, 0.11), (0.0, cab_y0 - 0.07, cl + 0.22), 4)
        add_box_to_bm(bm, (0.52, 0.025, 0.11), (0.0, bed_y1 + 0.025, cl + 0.28), 4)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    body_mesh = bpy.data.meshes.new(f"{kind}_Body_Mesh")
    assign_mat_index(body_mesh, body_mats)
    bm.to_mesh(body_mesh)
    bm.free()
    body_obj = bpy.data.objects.new("Body", body_mesh)
    bpy.context.collection.objects.link(body_obj)
    set_smooth(body_obj, 36.0)

    # Cab Glass
    bm_g = bmesh.new()
    add_box_to_bm(bm_g, (W * 0.84, 0.05, 0.64), (0.0, cab_y0 + 0.26, 1.50), 0, rot_x_deg=-21.0)
    add_box_to_bm(bm_g, (W * 0.99, cab_len * 0.56, 0.54), (0.0, cab_y0 + cab_len * 0.58, 1.50), 0)
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    glass_mesh = bpy.data.meshes.new(f"{kind}_Glass_Mesh")
    assign_mat_index(glass_mesh, [mats["glass"]])
    bm_g.to_mesh(glass_mesh)
    bm_g.free()
    glass_obj = bpy.data.objects.new("Glass", glass_mesh)
    bpy.context.collection.objects.link(glass_obj)
    set_smooth(glass_obj, 42.0)

    # Separate Truck Lamps
    bm_l = bmesh.new()
    for sx in (-1.0, 1.0):
        add_box_to_bm(bm_l, (0.28, 0.10, 0.16), (sx * (hw * 0.72), cab_y0 + 0.04, cl + 0.56), 0, bevel=0.015)
        add_box_to_bm(bm_l, (0.08, 0.09, 0.14), (sx * (hw * 0.88), cab_y0 + 0.08, cl + 0.56), 2, bevel=0.01)
        add_box_to_bm(bm_l, (0.28, 0.08, 0.11), (sx * (hw * 0.68), bed_y1 - 0.01, cl + 0.30), 1, bevel=0.01)
        add_box_to_bm(bm_l, (0.09, 0.08, 0.11), (sx * (hw * 0.86), bed_y1 - 0.01, cl + 0.30), 2, bevel=0.01)
    bmesh.ops.recalc_face_normals(bm_l, faces=bm_l.faces)
    lamp_mesh = bpy.data.meshes.new(f"{kind}_Lamps_Mesh")
    assign_mat_index(lamp_mesh, [mats["headlamp"], mats["taillamp"], mats["amber"]])
    bm_l.to_mesh(lamp_mesh)
    bm_l.free()
    lamp_obj = bpy.data.objects.new("Lamps", lamp_mesh)
    bpy.context.collection.objects.link(lamp_obj)
    set_smooth(lamp_obj, 40.0)

    return body_obj, glass_obj, lamp_obj


# ---------------------------------------------------------------------------
# Build & Export LOD0 (6 instances) + LOD1 (1 instance)
# ---------------------------------------------------------------------------
def build_vehicle_objects(
    kind: str,
    spec: dict,
    prefix: str,
    paint_rgb: tuple[float, float, float],
    lod_far: bool = False,
) -> list[bpy.types.Object]:
    mats = create_vehicle_materials(prefix, paint_rgb)
    if spec.get("is_truck"):
        body_obj, glass_obj, lamp_obj = build_truck_vehicle(kind, spec, mats, lod_far=lod_far)
    else:
        body_obj, glass_obj, lamp_obj = build_passenger_vehicle(kind, spec, mats, lod_far=lod_far)

    W = spec["W"]
    rr = spec["wheel_r"]
    ww = spec["wheel_w"]
    wx = W * 0.5 - ww * 0.50
    w_fl = build_wheel_object("Wheel_FL", rr, ww, Vector((-wx, spec["wheel_f"], rr)), mats, False, lod_far)
    w_fr = build_wheel_object("Wheel_FR", rr, ww, Vector((wx, spec["wheel_f"], rr)), mats, True, lod_far)
    w_rear = build_rear_axle_object("Wheels_Rear", rr, ww, wx, spec["wheel_r_pos"], mats, lod_far)
    return [body_obj, glass_obj, lamp_obj, w_fl, w_fr, w_rear]


def build_vehicle_set(kind: str, spec: dict) -> dict:
    # --- LOD0: exactly 6 instances (Body, Glass, Lamps, Wheel_FL, Wheel_FR, Wheels_Rear) ---
    clear_scene()
    lod0_objs = build_vehicle_objects(kind, spec, kind, (0.92, 0.92, 0.92), lod_far=False)
    for o in lod0_objs:
        apply_all_transforms(o)

    lod0_polys = sum(len(o.data.polygons) for o in lod0_objs)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    lod0_path = EXPORT_DIR / f"car_{kind}_lod0.glb"

    bpy.ops.object.select_all(action="DESELECT")
    for o in lod0_objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(lod0_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_normals=True,
    )

    # --- LOD1: 1 combined mesh ---
    clear_scene()
    far_objs = build_vehicle_objects(kind, spec, kind + "_far", (0.92, 0.92, 0.92), lod_far=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in far_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = far_objs[0]
    bpy.ops.object.join()
    joined = far_objs[0]
    joined.name = f"Car_{kind}_LOD1"
    apply_all_transforms(joined)

    bpy.ops.object.select_all(action="DESELECT")
    joined.select_set(True)
    bpy.context.view_layer.objects.active = joined

    lod1_polys = len(joined.data.polygons)
    lod1_path = EXPORT_DIR / f"car_{kind}_lod1.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(lod1_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_normals=True,
    )

    def sha256(p: Path) -> str:
        return hashlib.sha256(p.read_bytes()).hexdigest()

    return {
        "kind": kind,
        "label": spec["label"],
        "dimensions_m": [spec["L"], spec["W"], spec["H"]],
        "lod0_file": str(lod0_path.relative_to(SCRIPT_DIR.parent.parent.parent)),
        "lod0_instances": len(lod0_objs),
        "lod0_polys": lod0_polys,
        "lod0_bytes": lod0_path.stat().st_size,
        "lod0_sha256": sha256(lod0_path),
        "lod1_file": str(lod1_path.relative_to(SCRIPT_DIR.parent.parent.parent)),
        "lod1_instances": 1,
        "lod1_polys": lod1_polys,
        "lod1_bytes": lod1_path.stat().st_size,
        "lod1_sha256": sha256(lod1_path),
    }


def setup_studio_lighting_and_ground(scene: bpy.types.Scene) -> None:
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("VehicleStudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background") if world.node_tree else None
    if bg:
        bg.inputs["Color"].default_value = (0.48, 0.68, 0.94, 1.0)
        bg.inputs["Strength"].default_value = 1.25

    bpy.ops.mesh.primitive_plane_add(size=120.0, location=(0.0, 0.0, 0.0))
    ground = bpy.context.active_object
    ground.data.materials.append(make_pbr_mat("AsphaltRef", (0.16, 0.165, 0.175, 1.0), 0.78))

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = 4.4
    sun_data.color = (1.0, 0.95, 0.88)
    sun_obj = bpy.data.objects.new("Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(46), math.radians(-18), math.radians(36))
    bpy.context.collection.objects.link(sun_obj)


def render_closeup_pair(kind: str, spec: dict, out_png: Path) -> None:
    """Renders close-up 3/4 front AND 3/4 rear of one vehicle kind into a single composite image."""
    clear_scene()
    scene = bpy.context.scene
    setup_studio_lighting_and_ground(scene)
    scene.render.resolution_x = 800
    scene.render.resolution_y = 540

    build_vehicle_objects(kind, spec, f"cu_{kind}", spec["preview_rgb"], lod_far=False)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 48.0
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    dist = max(5.8, spec["L"] * 1.50)
    target = Vector((0.0, 0.0, spec["H"] * 0.48))

    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    tmp_front = RENDER_DIR / f"_tmp_{kind}_front.png"
    tmp_rear = RENDER_DIR / f"_tmp_{kind}_rear.png"

    # 3/4 Front
    cam_obj.location = Vector((-dist * 0.72, -dist * 0.78, 1.70))
    cam_obj.rotation_euler = (target - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(tmp_front)
    bpy.ops.render.render(write_still=True)

    # 3/4 Rear
    cam_obj.location = Vector((dist * 0.72, dist * 0.78, 1.75))
    cam_obj.rotation_euler = (target - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(tmp_rear)
    bpy.ops.render.render(write_still=True)

    im_f = bpy.data.images.load(str(tmp_front))
    im_r = bpy.data.images.load(str(tmp_rear))
    w, h = im_f.size[0], im_f.size[1]
    px_f = list(im_f.pixels)
    px_r = list(im_r.pixels)
    combo = bpy.data.images.new(f"combo_{kind}", width=w * 2, height=h, alpha=False)
    out_px = [0.0] * (w * 2 * h * 4)
    row_stride = w * 4
    out_stride = w * 2 * 4
    for y in range(h):
        src0 = y * row_stride
        dst0 = y * out_stride
        out_px[dst0 : dst0 + row_stride] = px_f[src0 : src0 + row_stride]
        out_px[dst0 + row_stride : dst0 + out_stride] = px_r[src0 : src0 + row_stride]
    combo.pixels.foreach_set(out_px)
    combo.filepath_raw = str(out_png)
    combo.file_format = "PNG"
    combo.save()
    bpy.data.images.remove(combo)
    bpy.data.images.remove(im_f)
    bpy.data.images.remove(im_r)
    tmp_front.unlink(missing_ok=True)
    tmp_rear.unlink(missing_ok=True)


def build_reference_person(location: Vector) -> bpy.types.Object:
    bm = bmesh.new()
    add_box_to_bm(bm, (0.14, 0.16, 0.82), (-0.10, 0.0, 0.41), 0, bevel=0.025)
    add_box_to_bm(bm, (0.14, 0.16, 0.82), (0.10, 0.0, 0.41), 0, bevel=0.025)
    add_box_to_bm(bm, (0.40, 0.22, 0.60), (0.0, 0.0, 1.12), 0, bevel=0.04)
    add_box_to_bm(bm, (0.11, 0.12, 0.56), (-0.27, 0.0, 1.12), 0, bevel=0.02)
    add_box_to_bm(bm, (0.11, 0.12, 0.56), (0.27, 0.0, 1.12), 0, bevel=0.02)
    res = bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=12, radius=0.115)
    for v in res["verts"]:
        v.co.z *= 1.12
        v.co += Vector((0.0, 0.0, 1.57))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("RefPerson_170cm_Mesh")
    mesh.materials.append(make_pbr_mat("RefPersonMat", (0.86, 0.28, 0.14, 1.0), 0.55))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("RefPerson_170cm", mesh)
    obj.location = location
    bpy.context.collection.objects.link(obj)
    set_smooth(obj, 45.0)
    return obj


def render_lineup(kinds: tuple[str, ...], out_png: Path) -> None:
    clear_scene()
    scene = bpy.context.scene
    setup_studio_lighting_and_ground(scene)
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 760
    scene.render.filepath = str(out_png)

    spacing = 3.55
    total_w = (len(kinds) + 1) * spacing
    start_x = -0.5 * total_w + 1.8
    build_reference_person(Vector((start_x - 1.15, -0.4, 0.0)))

    for i, kind in enumerate(kinds):
        spec = SPECS[kind]
        cx = start_x + (i + 0.4) * spacing
        objs = build_vehicle_objects(kind, spec, f"pv_{kind}", spec["preview_rgb"], lod_far=False)
        rot_m = Matrix.Rotation(math.radians(-38.0), 4, "Z")
        for o in objs:
            o.location = (rot_m @ o.location) + Vector((cx, 0.0, 0.0))
            o.rotation_euler.z = math.radians(-38.0)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    cam_dist = max(17.5, (len(kinds) + 1) * 3.6)
    cam_obj.location = (0.0, -cam_dist, 2.8)
    cam_obj.rotation_euler = (Vector((0.0, 0.0, 0.95)) - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.render.render(write_still=True)


def main() -> None:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--batch", choices=["core", "extra", "all"], default="all")
    ap.add_argument("--closeups", action="store_true", help="Render per-kind 3/4 front+rear closeups")
    args = ap.parse_args(argv)

    if args.batch == "core":
        kinds = CORE_KINDS
    elif args.batch == "extra":
        kinds = EXTRA_KINDS
    else:
        kinds = CORE_KINDS + EXTRA_KINDS

    manifest = []
    for k in kinds:
        info = build_vehicle_set(k, SPECS[k])
        manifest.append(info)
        print(
            f"[vehicles] {k}: LOD0={info['lod0_instances']} inst / {info['lod0_polys']} polys ({info['lod0_bytes']} B), "
            f"LOD1={info['lod1_instances']} inst / {info['lod1_polys']} polys ({info['lod1_bytes']} B)"
        )
        if args.closeups:
            out_cu = RENDER_DIR / f"vehicle_{k}_views.png"
            render_closeup_pair(k, SPECS[k], out_cu)
            print(f"[vehicles] closeup {out_cu}")

    if args.batch in ("core", "all"):
        render_lineup(CORE_KINDS, RENDER_DIR / "lineup_core_with_170cm.png")
    if args.batch in ("extra", "all"):
        render_lineup(EXTRA_KINDS, RENDER_DIR / "lineup_extra_with_170cm.png")

    manifest_path = EXPORT_DIR / "manifest.json"
    existing: dict[str, dict] = {}
    if manifest_path.exists():
        for item in json.loads(manifest_path.read_text(encoding="utf-8")):
            existing[item["kind"]] = item
    for item in manifest:
        existing[item["kind"]] = item
    ordered = [existing[k] for k in (CORE_KINDS + EXTRA_KINDS) if k in existing]
    manifest_path.write_text(json.dumps(ordered, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
