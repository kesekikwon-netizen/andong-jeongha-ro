"""Scripted Blender generator for Scene 1 hero street furniture meshes (lane street).

Run headless (one render at a time):
  "%LOCALAPPDATA%/Programs/Blender/blender.exe" --background --python assets/blender/street/build_street_meshes.py

Produces real-scale (1 Blender unit = 1 metre, +Y forward -> glTF Z-up/Y-up converted by Blender glTF exporter)
PBR-material GLB meshes ready for private Roblox upload once upload_directories is enabled:
  - assets/blender/street/Street_Hydrant.glb       (0.92 m tall Korean cast-iron fire hydrant)
  - assets/blender/street/Street_TrafficCone.glb   (0.70 m tall Korean PVC traffic cone with reflective bands)
  - assets/blender/street/Street_TrashBin.glb      (1.02 m tall Korean dual general/recycle sidewalk bin)
  - assets/blender/street/Street_SpeedCamera.glb   (0.62 m long Korean school-zone speed camera housing + hood)
Also renders one contact preview: assets/blender/street/preview_street_meshes.png
"""

import hashlib
import math
import os
from pathlib import Path

import bpy
import bmesh

OUT_DIR = Path(__file__).resolve().parent


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], metallic: float = 0.0, roughness: float = 0.5):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_cylinder(name: str, radius: float, depth: float, loc: tuple[float, float, float], rot=(0, 0, 0), verts=20, mat=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cone(name: str, r1: float, r2: float, depth: float, loc: tuple[float, float, float], verts=20, mat=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], bevel: float = 0.0, mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if mat:
        obj.data.materials.append(mat)
    return obj


def join_and_export(objs: list, glb_path: Path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = glb_path.stem
    bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_materials="EXPORT",
    )
    return obj


def build_hydrant(offset_x: float = 0.0):
    red = make_mat("HydrantRed", (0.72, 0.09, 0.07, 1.0), metallic=0.35, roughness=0.38)
    yellow = make_mat("HydrantYellow", (0.90, 0.72, 0.12, 1.0), metallic=0.2, roughness=0.4)
    dark = make_mat("HydrantCapDark", (0.18, 0.19, 0.21, 1.0), metallic=0.6, roughness=0.45)
    parts = [
        add_cylinder("BaseFlange", 0.18, 0.07, (offset_x, 0, 0.035), mat=red),
        add_cylinder("LowerBody", 0.125, 0.62, (offset_x, 0, 0.38), mat=red),
        add_cylinder("MidCollar", 0.145, 0.06, (offset_x, 0, 0.69), mat=red),
        add_cylinder("UpperDome", 0.13, 0.12, (offset_x, 0, 0.78), mat=red),
        add_cylinder("TopNut", 0.045, 0.08, (offset_x, 0, 0.88), verts=6, mat=yellow),
        add_cylinder("NozzleSide", 0.055, 0.34, (offset_x, 0, 0.54), rot=(0, math.pi / 2, 0), mat=red),
        add_cylinder("NozzleCapL", 0.06, 0.03, (offset_x - 0.175, 0, 0.54), rot=(0, math.pi / 2, 0), mat=dark),
        add_cylinder("NozzleCapR", 0.06, 0.03, (offset_x + 0.175, 0, 0.54), rot=(0, math.pi / 2, 0), mat=dark),
        add_cylinder("NozzleFront", 0.062, 0.10, (offset_x, -0.14, 0.52), rot=(math.pi / 2, 0, 0), mat=red),
    ]
    return parts


def build_traffic_cone(offset_x: float = 0.0):
    rubber = make_mat("ConeRubber", (0.10, 0.11, 0.12, 1.0), roughness=0.85)
    orange = make_mat("ConeOrange", (0.86, 0.22, 0.06, 1.0), roughness=0.42)
    white = make_mat("ConeReflective", (0.94, 0.94, 0.92, 1.0), roughness=0.22)
    parts = [
        add_box("Base", (0.36, 0.36, 0.045), (offset_x, 0, 0.0225), bevel=0.01, mat=rubber),
        add_cone("Lower", 0.135, 0.088, 0.29, (offset_x, 0, 0.19), mat=orange),
        add_cone("Reflector", 0.088, 0.066, 0.14, (offset_x, 0, 0.405), mat=white),
        add_cone("Upper", 0.066, 0.036, 0.21, (offset_x, 0, 0.58), mat=orange),
    ]
    return parts


def build_trash_bin(offset_x: float = 0.0):
    body_m = make_mat("BinBody", (0.20, 0.23, 0.25, 1.0), metallic=0.45, roughness=0.48)
    hood_m = make_mat("BinHood", (0.14, 0.16, 0.18, 1.0), metallic=0.55, roughness=0.42)
    green_m = make_mat("BinGeneral", (0.14, 0.42, 0.24, 1.0), roughness=0.4)
    blue_m = make_mat("BinRecycle", (0.12, 0.36, 0.64, 1.0), roughness=0.4)
    parts = [
        add_box("Plinth", (0.82, 0.42, 0.08), (offset_x, 0, 0.04), bevel=0.008, mat=hood_m),
        add_box("Cabinet", (0.84, 0.44, 0.74), (offset_x, 0, 0.45), bevel=0.015, mat=body_m),
        add_box("Hood", (0.88, 0.48, 0.18), (offset_x, 0, 0.91), bevel=0.025, mat=hood_m),
        add_box("SlotGeneral", (0.34, 0.04, 0.16), (offset_x - 0.20, -0.22, 0.68), bevel=0.008, mat=green_m),
        add_box("SlotRecycle", (0.34, 0.04, 0.16), (offset_x + 0.20, -0.22, 0.68), bevel=0.008, mat=blue_m),
    ]
    return parts


def build_speed_camera(offset_x: float = 0.0):
    white = make_mat("CamWhite", (0.90, 0.91, 0.91, 1.0), metallic=0.25, roughness=0.35)
    dark = make_mat("CamDark", (0.10, 0.11, 0.12, 1.0), metallic=0.4, roughness=0.3)
    glass = make_mat("CamLens", (0.04, 0.06, 0.10, 1.0), metallic=0.1, roughness=0.08)
    parts = [
        add_box("Housing", (0.30, 0.56, 0.26), (offset_x, 0, 0.15), bevel=0.015, mat=white),
        add_box("SunVisor", (0.33, 0.66, 0.03), (offset_x, -0.05, 0.29), bevel=0.006, mat=white),
        add_box("FrontPlate", (0.26, 0.04, 0.21), (offset_x, -0.285, 0.15), mat=dark),
        add_cylinder("Lens", 0.065, 0.05, (offset_x, -0.31, 0.15), rot=(math.pi / 2, 0, 0), mat=glass),
        add_box("Bracket", (0.14, 0.16, 0.08), (offset_x, 0.0, 0.02), mat=dark),
    ]
    return parts


def main():
    specs = [
        ("Street_Hydrant", build_hydrant, 0.92),
        ("Street_TrafficCone", build_traffic_cone, 0.70),
        ("Street_TrashBin", build_trash_bin, 1.00),
        ("Street_SpeedCamera", build_speed_camera, 0.31),
    ]
    exported = []
    for name, fn, height_m in specs:
        clear_scene()
        objs = fn(0.0)
        glb = OUT_DIR / f"{name}.glb"
        join_and_export(objs, glb)
        sha = hashlib.sha256(glb.read_bytes()).hexdigest()
        exported.append((name, glb.name, glb.stat().st_size, height_m, sha))
        print(f"EXPORTED {glb.name} bytes={glb.stat().st_size} sha256={sha}")

    # Render one combined preview sheet so all 4 meshes are visually verified
    clear_scene()
    x_positions = [-1.5, -0.5, 0.5, 1.5]
    for (_, fn, _), x in zip(specs, x_positions):
        fn(x)
    # Ground plane
    ground = add_box("Floor", (6.0, 4.0, 0.05), (0, 0, -0.025), mat=make_mat("FloorMat", (0.72, 0.71, 0.69, 1.0), roughness=0.85))
    # Sun + Camera
    bpy.ops.object.light_add(type="SUN", location=(4, -4, 6), rotation=(0.7, 0.2, 0.6))
    bpy.context.active_object.data.energy = 3.5
    bpy.ops.object.camera_add(location=(0.0, -4.0, 1.6), rotation=(math.radians(72), 0, 0))
    cam = bpy.context.active_object
    bpy.context.scene.camera = cam
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in scene.render.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    scene.render.resolution_x = 960
    scene.render.resolution_y = 480
    scene.render.filepath = str(OUT_DIR / "preview_street_meshes.png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED preview_street_meshes.png")


if __name__ == "__main__":
    main()
