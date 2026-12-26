"""Headless Blender mesh generator for the Jeongha-dong children's park playground (lane signs, commit 1/2).

Original designs only (no maker's product copies, no logos, no text). Four game-ready GLB meshes, metre scale,
Y-up glTF 2.0 binary, one object + one UV map per file, every file <= 4000 triangles:

  1. playground_castle_roof.glb       scalloped pagoda-style hip roof cap for the climbing castle tower
                                      (3.2 m square eave, 1.2 m tall, origin = centre of the eave line)
  2. playground_tube_slide_bend.glb   90 degree enclosed tube slide elbow with a 0.4 m descent
                                      (inner diameter ~0.77 m, origin = centre of the inlet, heading +X)
  3. playground_spring_whale.glb      rounded original whale spring rider on a coil spring
                                      (~1.5 m long, origin = centre of the base plate underside)
  4. playground_basket_nest.glb       woven circular saucer / nest swing shell with four rope posts
                                      (1.26 m outer diameter, origin = centre of the shell underside)

Run (one Blender process only):
  %LOCALAPPDATA%/Programs/Blender/blender.exe --background --python assets/blender/signs/build_playground_meshes.py
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT_DIR = Path(__file__).resolve().parent
MAX_TRIS = 4000
TAU = math.tau


# ----------------------------------------------------------------------------------------------
# Scene / material helpers
# ----------------------------------------------------------------------------------------------
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, roughness=0.5, metallic=0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return m


class Builder:
    """One bmesh + one UV layer + ordered material list; everything is written into a single object."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []

    def add_mat(self, mat):
        self.mats.append(mat)
        return len(self.mats) - 1

    def face(self, verts, uvs, mat_index, smooth=True):
        f = self.bm.faces.new(verts)
        f.material_index = mat_index
        f.smooth = smooth
        for loop, uv in zip(f.loops, uvs):
            loop[self.uv].uv = uv
        return f

    def tri_count(self):
        return sum(len(f.verts) - 2 for f in self.bm.faces)

    def finish_and_export(self, filename):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        tris = self.tri_count()
        assert tris <= MAX_TRIS, f"{filename}: {tris} triangles exceeds {MAX_TRIS}"
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.mats:
            mesh.materials.append(m)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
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
        dims = obj.dimensions
        print(
            f"[blender:playground] exported {path.name}: tris={tris}, verts={len(mesh.vertices)}, "
            f"dims(m)=({dims.x:.3f}, {dims.y:.3f}, {dims.z:.3f}), materials={len(mesh.materials)}"
        )


def _val(x, j):
    return x(j) if callable(x) else x


def bridge(b, ring_a, ring_b, mat, v0, v1, smooth=True):
    """Connect two closed vertex rings with quads (triangles where a ring collapses to a pole)."""
    n = len(ring_a)
    for i in range(n):
        i2 = (i + 1) % n
        quad = [
            (ring_a[i], (i / n, v0)),
            (ring_a[i2], ((i + 1) / n, v0)),
            (ring_b[i2], ((i + 1) / n, v1)),
            (ring_b[i], (i / n, v1)),
        ]
        verts, uvs = [], []
        for v, uv in quad:
            if v in verts:
                continue
            verts.append(v)
            uvs.append(uv)
        if len(verts) >= 3:
            b.face(verts, uvs, mat, smooth)


def lathe(b, profile, segs, mat, smooth=True, matrix=None, weave=None):
    """Spin a (radius, z) profile around local +Z. Points with radius 0 become poles."""
    n = len(profile)
    rings = []
    for j, (r, z) in enumerate(profile):
        if r < 1e-6:
            co = Vector((0.0, 0.0, z))
            if matrix is not None:
                co = matrix @ co
            v = b.bm.verts.new(co)
            rings.append([v] * segs)
            continue
        row = []
        for i in range(segs):
            a = TAU * i / segs
            rr, zz = (r, z)
            if weave is not None:
                rr, zz = weave(j, r, z, a)
            co = Vector((rr * math.cos(a), rr * math.sin(a), zz))
            if matrix is not None:
                co = matrix @ co
            row.append(b.bm.verts.new(co))
        rings.append(row)
    for j in range(n - 1):
        bridge(
            b,
            rings[j],
            rings[j + 1],
            _val(mat, j),
            j / (n - 1),
            (j + 1) / (n - 1),
            _val(smooth, j),
        )
    return rings


def ellipsoid(b, center, semi, mat, segs=16, rings=8, rot=None):
    prof = []
    for k in range(rings + 1):
        phi = -math.pi / 2 + math.pi * k / rings
        prof.append((math.cos(phi), math.sin(phi)))
    m = Matrix.Translation(Vector(center))
    if rot is not None:
        m = m @ rot
    m = m @ Matrix.Diagonal((semi[0], semi[1], semi[2], 1.0))
    return lathe(b, prof, segs, mat, True, m)


def cylinder(b, center, radius, height, mat, segs=16, rot=None, smooth=False):
    """Capped cylinder, base centred at `center`, axis +Z (or rotated by `rot`)."""
    m = Matrix.Translation(Vector(center))
    if rot is not None:
        m = m @ rot
    prof = [(0.0, 0.0), (radius, 0.0), (radius, height), (0.0, height)]
    return lathe(b, prof, segs, mat, smooth, m)


def smoothstep(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


# ----------------------------------------------------------------------------------------------
# 1. Castle tower roof: scalloped pagoda-style hip roof
# ----------------------------------------------------------------------------------------------
def build_castle_roof():
    clear_scene()
    b = Builder("PlaygroundCastleRoof")
    m_roof = b.add_mat(make_mat("RoofSteelTile", (0.86, 0.34, 0.16, 1.0), roughness=0.55))
    m_wood = b.add_mat(make_mat("RoofFasciaTimber", (0.50, 0.32, 0.18, 1.0), roughness=0.72))
    m_under = b.add_mat(make_mat("RoofUnderside", (0.93, 0.86, 0.70, 1.0), roughness=0.85))
    m_gold = b.add_mat(make_mat("RoofFinialBrass", (0.86, 0.68, 0.22, 1.0), roughness=0.30, metallic=0.85))

    segs = 96  # 24 scallops x 4 vertices
    half = 1.60  # half width of the eave at the wall mid points
    height = 1.15  # rise from eave line to apex
    sq_n = 5.0  # super-ellipse exponent -> softly squared plan
    scallops = 24
    thickness = 0.075

    def plan_radius(a):
        return half / ((abs(math.cos(a)) ** sq_n + abs(math.sin(a)) ** sq_n) ** (1.0 / sq_n))

    def top_y(t, a):
        # concave swoop + upturned corners at the eave (pagoda curl)
        corner = max(0.0, min(1.0, (plan_radius(a) / half - 1.0) / 0.30))
        return height * (1.0 - t) ** 1.55 + 0.17 * corner * (t**5)

    def scallop(a):
        return 0.065 * abs(math.sin(a * scallops * 0.5))

    def ring(fn):
        row = []
        for i in range(segs):
            a = TAU * i / segs
            r, y = fn(a)
            row.append(b.bm.verts.new((r * math.cos(a), r * math.sin(a), y)))
        return row

    def pole(y):
        v = b.bm.verts.new((0.0, 0.0, y))
        return [v] * segs

    top_ts = [0.0, 0.10, 0.24, 0.42, 0.62, 0.82, 1.0]
    under_ts = [0.90, 0.68, 0.42, 0.18, 0.0]

    rings = []  # (ring, material for band to NEXT ring, smooth)
    for t in top_ts:
        if t == 0.0:
            rings.append(pole(height))
        else:
            rings.append(ring(lambda a, t=t: (plan_radius(a) * t, top_y(t, a))))
    # fascia: outer lip then scalloped hem
    rings.append(ring(lambda a: (plan_radius(a) * 1.018, top_y(1.0, a) - 0.025)))
    rings.append(ring(lambda a: (plan_radius(a) * 1.018, top_y(1.0, a) - 0.17 - scallop(a))))
    for t in under_ts:
        if t == 0.0:
            rings.append(pole(height - thickness))
        else:
            rings.append(ring(lambda a, t=t: (plan_radius(a) * t * 0.985, top_y(t, a) - thickness)))

    n_top = len(top_ts)  # rings[0..n_top-1] top surface
    bands = len(rings) - 1
    for j in range(bands):
        if j < n_top - 1:
            mat, smooth = m_roof, True
        elif j == n_top - 1:
            mat, smooth = m_wood, False  # eave lip
        elif j == n_top:
            mat, smooth = m_wood, False  # scalloped hem
        else:
            mat, smooth = m_under, True
        bridge(b, rings[j], rings[j + 1], mat, j / bands, (j + 1) / bands, smooth)

    # finial: brass ball on a short stem
    cylinder(b, (0.0, 0.0, height - 0.01), 0.028, 0.14, m_gold, segs=8)
    ellipsoid(b, (0.0, 0.0, height + 0.17), (0.075, 0.075, 0.075), m_gold, segs=10, rings=6)

    b.finish_and_export("playground_castle_roof.glb")


# ----------------------------------------------------------------------------------------------
# 2. Enclosed tube slide elbow
# ----------------------------------------------------------------------------------------------
def build_tube_slide_bend():
    clear_scene()
    b = Builder("PlaygroundTubeSlideBend")
    m_tube = b.add_mat(make_mat("TubeOuterShell", (0.97, 0.60, 0.10, 1.0), roughness=0.32))
    m_steel = b.add_mat(make_mat("TubeFlangeSteel", (0.62, 0.65, 0.68, 1.0), roughness=0.38, metallic=0.80))
    m_inner = b.add_mat(make_mat("TubeInnerGlide", (0.98, 0.84, 0.46, 1.0), roughness=0.22))

    bend_r = 1.10
    drop = 0.40
    r_inner = 0.385
    r_body = 0.420
    r_flange = 0.462
    segs = 24
    arc_len = bend_r * math.pi / 2.0
    fl = 0.045 / arc_len  # flange band length as arc fraction

    # (arc fraction, outer radius) stations; repeated fractions create the flange steps
    stations = [(0.0, r_flange), (fl, r_flange), (fl, r_body), (fl * 1.9, r_body)]
    body_steps = 14
    for k in range(1, body_steps):
        stations.append((fl * 1.9 + (1.0 - 2 * fl * 1.9) * k / body_steps, r_body))
    stations += [(1.0 - fl * 1.9, r_body), (1.0 - fl, r_body), (1.0 - fl, r_flange), (1.0, r_flange)]

    def frame(f):
        phi = f * math.pi / 2.0
        p = Vector((bend_r * math.sin(phi), bend_r * (1.0 - math.cos(phi)), -drop * f))
        tang = Vector((bend_r * math.cos(phi), bend_r * math.sin(phi), -drop * 2.0 / math.pi)).normalized()
        up0 = Vector((0.0, 0.0, 1.0))
        up = (up0 - tang * up0.dot(tang)).normalized()
        side = tang.cross(up)
        return p, up, side

    def ring_at(f, radius):
        p, up, side = frame(f)
        row = []
        for i in range(segs):
            a = TAU * i / segs
            row.append(b.bm.verts.new(p + (up * math.cos(a) + side * math.sin(a)) * radius))
        return row

    outer = [ring_at(f, r) for f, r in stations]
    inner = [ring_at(f, r_inner) for f, _ in stations]
    n = len(stations)
    for j in range(n - 1):
        is_step = abs(stations[j][0] - stations[j + 1][0]) < 1e-9
        flange_band = stations[j][1] > r_body + 1e-6 or stations[j + 1][1] > r_body + 1e-6
        mat_o = m_steel if flange_band else m_tube
        v0, v1 = stations[j][0], stations[j + 1][0]
        bridge(b, outer[j], outer[j + 1], mat_o, v0, v1, smooth=not is_step and not flange_band)
        if not is_step:
            bridge(b, inner[j], inner[j + 1], m_inner, v0, v1, smooth=True)
    # annular end faces (outer ring <-> inner ring)
    for idx in (0, n - 1):
        bridge(b, outer[idx], inner[idx], m_steel, 0.0, 1.0, smooth=False)

    b.finish_and_export("playground_tube_slide_bend.glb")


# ----------------------------------------------------------------------------------------------
# 3. Whale spring rider
# ----------------------------------------------------------------------------------------------
def helix_tube(b, coil_r, tube_r, z0, z1, turns, per_turn, segs, mat):
    total = int(turns * per_turn)
    rings = []
    for k in range(total + 1):
        t = k / total
        ang = TAU * turns * t
        p = Vector((coil_r * math.cos(ang), coil_r * math.sin(ang), z0 + (z1 - z0) * t))
        radial = Vector((math.cos(ang), math.sin(ang), 0.0))
        tang = Vector(
            (
                -coil_r * math.sin(ang) * TAU * turns,
                coil_r * math.cos(ang) * TAU * turns,
                (z1 - z0),
            )
        ).normalized()
        binorm = tang.cross(radial).normalized()
        row = []
        for i in range(segs):
            a = TAU * i / segs
            row.append(b.bm.verts.new(p + (radial * math.cos(a) + binorm * math.sin(a)) * tube_r))
        rings.append(row)
    for j in range(total):
        bridge(b, rings[j], rings[j + 1], mat, j / total, (j + 1) / total, True)
    for ring_ in (rings[0], rings[-1]):
        b.face(list(ring_), [(0.5 + 0.5 * math.cos(TAU * i / segs), 0.5 + 0.5 * math.sin(TAU * i / segs)) for i in range(segs)], mat, False)


def build_spring_whale():
    clear_scene()
    b = Builder("PlaygroundSpringWhale")
    m_body = b.add_mat(make_mat("WhaleBodyTeal", (0.14, 0.52, 0.80, 1.0), roughness=0.42))
    m_belly = b.add_mat(make_mat("WhaleBellyCream", (0.96, 0.91, 0.78, 1.0), roughness=0.55))
    m_eye = b.add_mat(make_mat("WhaleEye", (0.07, 0.08, 0.10, 1.0), roughness=0.25))
    m_spring = b.add_mat(make_mat("SpringRed", (0.80, 0.14, 0.12, 1.0), roughness=0.35, metallic=0.55))
    m_plate = b.add_mat(make_mat("SpringPlateSteel", (0.58, 0.60, 0.64, 1.0), roughness=0.40, metallic=0.80))
    m_grip = b.add_mat(make_mat("WhaleHandleYellow", (0.96, 0.78, 0.16, 1.0), roughness=0.38))

    # base + spring + seat plate
    cylinder(b, (0.0, 0.0, 0.0), 0.30, 0.028, m_plate, segs=24)
    helix_tube(b, coil_r=0.095, tube_r=0.020, z0=0.040, z1=0.300, turns=4, per_turn=16, segs=6, mat=m_spring)
    cylinder(b, (0.0, 0.0, 0.300), 0.135, 0.028, m_plate, segs=24)

    zc = 0.64  # body centre height
    # body (nose points +X), belly patch, head swell
    ellipsoid(b, (0.0, 0.0, zc), (0.500, 0.305, 0.300), m_body, segs=24, rings=12)
    ellipsoid(b, (0.02, 0.0, zc - 0.045), (0.455, 0.275, 0.262), m_belly, segs=20, rings=10)
    ellipsoid(b, (0.27, 0.0, zc + 0.02), (0.250, 0.270, 0.265), m_body, segs=16, rings=8)
    # tail stalk rising to the fluke
    ellipsoid(b, (-0.52, 0.0, zc + 0.11), (0.300, 0.135, 0.125), m_body, segs=16, rings=8)
    # fluke: two flat lobes that overlap the end of the tail stalk
    for sy in (-1.0, 1.0):
        lobe_rot = Matrix.Rotation(math.radians(sy * -14.0), 4, "X")
        ellipsoid(b, (-0.80, sy * 0.125, zc + 0.20), (0.160, 0.170, 0.040), m_body, segs=14, rings=6, rot=lobe_rot)
    # pectoral fins
    for sy in (-1.0, 1.0):
        fin_rot = Matrix.Rotation(math.radians(sy * 24.0), 4, "X")
        ellipsoid(b, (0.10, sy * 0.315, zc - 0.10), (0.140, 0.036, 0.080), m_body, segs=12, rings=6, rot=fin_rot)
    # eyes
    for sy in (-1.0, 1.0):
        ellipsoid(b, (0.42, sy * 0.205, zc + 0.095), (0.045, 0.045, 0.045), m_eye, segs=10, rings=6)
    # handle bar across the back (axis along Y), two grips
    rot_y_axis = Matrix.Rotation(math.radians(-90.0), 4, "X")
    cylinder(b, (0.05, -0.20, zc + 0.335), 0.018, 0.40, m_grip, segs=10, rot=rot_y_axis, smooth=True)
    for sy in (-0.17, 0.17):
        cylinder(b, (0.05, sy, zc + 0.20), 0.016, 0.14, m_grip, segs=8)

    b.finish_and_export("playground_spring_whale.glb")


# ----------------------------------------------------------------------------------------------
# 4. Woven basket / nest swing shell
# ----------------------------------------------------------------------------------------------
def build_basket_nest():
    clear_scene()
    b = Builder("PlaygroundBasketNest")
    m_weave = b.add_mat(make_mat("NestWeaveOuter", (0.78, 0.56, 0.32, 1.0), roughness=0.88))
    m_rim = b.add_mat(make_mat("NestRimBrown", (0.43, 0.27, 0.14, 1.0), roughness=0.70))
    m_inner = b.add_mat(make_mat("NestWeaveInner", (0.66, 0.45, 0.25, 1.0), roughness=0.90))
    m_post = b.add_mat(make_mat("NestRopePostSteel", (0.55, 0.58, 0.62, 1.0), roughness=0.40, metallic=0.80))

    rim_r = 0.60  # rim tube centre radius
    rim_z = 0.262
    tube = 0.030
    floor_r = 0.30

    profile = [(0.0, 0.0)]
    n_out = 13
    for k in range(n_out):
        s = k / (n_out - 1)
        profile.append((floor_r + (rim_r + tube - floor_r) * s, 0.26 * (s**1.7)))
    outer_count = len(profile)  # profile[0..outer_count-1] = outer shell
    for deg in (36, 72, 108, 144, 180):  # semicircular rim, outer side -> over the top -> inner side
        phi = math.radians(deg)
        profile.append((rim_r + tube * math.cos(phi), rim_z + tube * math.sin(phi)))
    rim_count = len(profile) - outer_count
    n_in = 7
    for k in range(n_in):
        s = 1.0 - k / (n_in - 1)
        profile.append((floor_r - 0.02 + (rim_r - tube - floor_r + 0.02) * s, 0.03 + 0.23 * (s**1.7)))
    profile.append((0.0, 0.03))

    def weave(j, r, z, a):
        if 1 <= j < outer_count:
            # basket weave: alternate rings are shifted by half a strand
            amp = 0.010 * math.sin(a * 16.0 + (j % 2) * math.pi)
            return r + amp, z
        return r, z

    def band_mat(j):
        if j < outer_count - 1:
            return m_weave
        if j < outer_count - 1 + rim_count:
            return m_rim
        return m_inner

    lathe(b, profile, 64, band_mat, True, None, weave)

    # four rope posts on the rim (swing ropes clip here)
    for k in range(4):
        a = TAU * k / 4 + math.pi / 4
        cylinder(
            b,
            (rim_r * math.cos(a), rim_r * math.sin(a), rim_z + tube * 0.6),
            0.020,
            0.085,
            m_post,
            segs=8,
        )

    b.finish_and_export("playground_basket_nest.glb")


if __name__ == "__main__":
    build_castle_roof()
    build_tube_slide_bend()
    build_spring_whale()
    build_basket_nest()
