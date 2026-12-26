"""Headless Blender mesh generator for lane signs (Jeongha-dong, Andong).
Exports 3 lightweight, meter-scale, pivot-centered GLB meshes for Korean street signage:
  1. korean_awning_scalloped.glb   — sloped corrugated shop awning with aluminum end-caps & scalloped valance
  2. korean_projecting_bracket.glb — chamfered projecting lightbox casing + twin bolted steel wall brackets
  3. korean_barber_pole.glb        — Korean hair-salon chrome-capped sign cylinder + wall mount arm

Run:
  %LOCALAPPDATA%/Programs/Blender/blender.exe --background --python assets/blender/signs/build_sign_meshes.py
"""

import math
from pathlib import Path
import bpy
import bmesh

OUT_DIR = Path(__file__).resolve().parent


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export_glb(filename: str):
    path = OUT_DIR / filename
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    print(f"[blender:signs] exported {path.name}")


def make_mat(name: str, rgba: tuple, roughness: float = 0.5, metallic: float = 0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return m


def build_korean_awning():
    """Unit 1.0m-wide x 0.95m-projection Korean shop awning with gentle ribs and scalloped hem."""
    clear_scene()
    fabric_mat = make_mat("AwningFabric", (0.14, 0.28, 0.52, 1.0), roughness=0.82, metallic=0.0)
    alu_mat = make_mat("AwningAluminum", (0.68, 0.70, 0.73, 1.0), roughness=0.35, metallic=0.85)

    # Sloped canopy with slight wave/rib profile (width=1.0, proj=0.95, drop=0.34)
    mesh = bpy.data.meshes.new("AwningCanopy")
    obj = bpy.data.objects.new("AwningCanopy", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(fabric_mat)

    bm = bmesh.new()
    nx = 12
    w, proj, drop = 1.0, 0.95, 0.34
    top_row = []
    bot_row = []
    val_row = []
    for i in range(nx + 1):
        u = -w / 2 + (w * i / nx)
        rib = 0.012 * math.sin(i * math.pi)
        v_top = bm.verts.new((u, 0.0, 0.17 + rib))
        v_bot = bm.verts.new((u, -proj, -0.17 + rib))
        scallop = -0.22 - 0.035 * abs(math.sin(i * math.pi * 0.5))
        v_val = bm.verts.new((u, -proj, -0.17 + scallop))
        top_row.append(v_top)
        bot_row.append(v_bot)
        val_row.append(v_val)
    for i in range(nx):
        bm.faces.new((top_row[i], top_row[i + 1], bot_row[i + 1], bot_row[i]))
        bm.faces.new((bot_row[i], bot_row[i + 1], val_row[i + 1], val_row[i]))
    bm.to_mesh(mesh)
    bm.free()

    # Solidify slightly for 2-sided visibility
    mod = obj.modifiers.new("Solidify", "SOLIDIFY")
    mod.thickness = 0.018

    # Top cassette bar
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.05, 0.20))
    cas = bpy.context.active_object
    cas.name = "AwningCassette"
    cas.scale = (1.02, 0.10, 0.09)
    cas.data.materials.append(alu_mat)
    bpy.ops.object.transform_apply(scale=True)

    export_glb("korean_awning_scalloped.glb")


def build_projecting_bracket():
    """Chamfered vertical projecting lightbox housing (0.42m out x 1.8m tall x 0.13m thick) + brackets."""
    clear_scene()
    steel_mat = make_mat("BracketSteel", (0.18, 0.20, 0.22, 1.0), roughness=0.42, metallic=0.85)
    face_mat = make_mat("LightboxAcrylic", (0.94, 0.94, 0.92, 1.0), roughness=0.28, metallic=0.0)

    # Outer beveled aluminum casing
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.31, 0.0))
    box = bpy.context.active_object
    box.name = "ProjectingHousing"
    box.scale = (0.13, 0.42, 1.80)
    box.data.materials.append(face_mat)
    bpy.ops.object.transform_apply(scale=True)
    bev = box.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.014
    bev.segments = 2

    # Spine + 2 bolted steel mounting brackets
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.10, 0.0))
    spine = bpy.context.active_object
    spine.name = "BracketSpine"
    spine.scale = (0.15, 0.05, 1.84)
    spine.data.materials.append(steel_mat)
    bpy.ops.object.transform_apply(scale=True)

    for idx, sz in enumerate((-0.72, 0.72), 1):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.05, sz))
        arm = bpy.context.active_object
        arm.name = f"WallBracket_{idx}"
        arm.scale = (0.07, 0.12, 0.07)
        arm.data.materials.append(steel_mat)
        bpy.ops.object.transform_apply(scale=True)

        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, sz))
        plate = bpy.context.active_object
        plate.name = f"WallPlate_{idx}"
        plate.scale = (0.14, 0.015, 0.14)
        plate.data.materials.append(steel_mat)
        bpy.ops.object.transform_apply(scale=True)

    export_glb("korean_projecting_bracket.glb")


def build_barber_pole():
    """Korean hair-salon sign cylinder (0.58m tall x 0.18m dia) with chrome end domes & wall bracket."""
    clear_scene()
    chrome_mat = make_mat("ChromeCap", (0.82, 0.84, 0.86, 1.0), roughness=0.18, metallic=0.95)
    body_mat = make_mat("SignCylinder", (0.88, 0.22, 0.24, 1.0), roughness=0.25, metallic=0.05)

    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.09, depth=0.50, location=(0.0, -0.16, 0.0))
    cyl = bpy.context.active_object
    cyl.name = "PoleBody"
    cyl.data.materials.append(body_mat)

    for idx, sz in enumerate((-0.26, 0.26), 1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.095, location=(0.0, -0.16, sz))
        cap = bpy.context.active_object
        cap.name = f"ChromeCap_{idx}"
        cap.scale = (1.0, 1.0, 0.65)
        cap.data.materials.append(chrome_mat)
        bpy.ops.object.transform_apply(scale=True)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.06, 0.0))
    arm = bpy.context.active_object
    arm.name = "WallMount"
    arm.scale = (0.06, 0.14, 0.42)
    arm.data.materials.append(chrome_mat)
    bpy.ops.object.transform_apply(scale=True)

    export_glb("korean_barber_pole.glb")


if __name__ == "__main__":
    build_korean_awning()
    build_projecting_bracket()
    build_barber_pole()
