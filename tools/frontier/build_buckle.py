"""Builds the corrected belt buckle from the painted Meshy model, for all five variants (they differ only in textures and the gems).

blender -b --factory-startup -P tools/frontier/build_buckle.py

Fixes: the lumpy relief on the front (decoration baked into geometry) and the small holes are cut away and replaced with a clean plate
inside the Meshy rim; the back (which carried a mirrored copy of the front's picture) becomes a plain plate with a hook stud.
The rim, side and belt loop keep the Meshy geometry, UVs and paint. The buckle lies flat, face up (Godot +Y), resting on loop and stud.
Materials: Body (rim and loop, the Meshy atlas layout), Face (planar), Back (planar, mirrored), Turquoise (the "Gems" object).
Writes assets/frontier/belt_buckle/belt_buckle.glb and art_src/frontier/blend/belt_buckle.blend.
"""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "art_src", "frontier", "meshy", "belt_buckle_texture.glb")
GLB = os.path.join(ROOT, "assets", "frontier", "belt_buckle", "belt_buckle.glb")
BLEND = os.path.join(ROOT, "art_src", "frontier", "blend", "belt_buckle.blend")

CX, A, B = -0.034, 0.442, 0.341      # the oval's middle and half-axes (x, z), front toward -Y, as imported
R_CUT = 0.865                        # the plates reach this far (fraction of the oval); outside it is the Meshy rim

def radius(v):
    return math.hypot((v.x - CX) / A, v.z / B)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
ob.name = "Buckle"
me = ob.data
body = me.materials[0]
body.name = "Body"
face_mat = bpy.data.materials.new("Face")
back_mat = bpy.data.materials.new("Back")
me.materials.append(face_mat)
me.materials.append(back_mat)

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)

# the main shell (the belt loop is a separate island and stays untouched)
def island(v0):
    seen = {v0}
    stack = [v0]
    while stack:
        a = stack.pop()
        for e in a.link_edges:
            b = e.other_vert(a)
            if b not in seen:
                seen.add(b)
                stack.append(b)
    return seen

left = set(bm.verts)
islands = []
while left:
    i = island(next(iter(left)))
    islands.append(i)
    left -= i
main = max(islands, key=len)

# split every edge of the shell that crosses the cut ellipse, then join the new points, so the cut is a clean oval
new = []
for e in [e for e in bm.edges if e.verts[0] in main]:
    p, q = e.verts
    rp, rq = radius(p.co), radius(q.co)
    if (rp - R_CUT) * (rq - R_CUT) >= 0 or abs(rp - R_CUT) < 0.004 or abs(rq - R_CUT) < 0.004:
        continue
    lo, hi = 0.0, 1.0
    for _ in range(30):
        mid = (lo + hi) / 2
        if (radius(p.co.lerp(q.co, mid)) - R_CUT) * (rp - R_CUT) > 0:
            lo = mid
        else:
            hi = mid
    _e, v = bmesh.utils.edge_split(e, p, lo)
    new.append(v)
    main.add(v)
on_cut = {v for v in main if abs(radius(v.co) - R_CUT) < 0.0045}
for f in list(bm.faces):
    vs = [v for v in f.verts if v in on_cut]
    if len(vs) >= 2 and f.verts[0] in main:
        for i in range(len(vs)):
            for j in range(i + 1, len(vs)):
                if vs[i].is_valid and vs[j].is_valid and any(f2 for f2 in vs[i].link_faces if vs[j] in f2.verts):
                    bmesh.ops.connect_verts(bm, verts=[vs[i], vs[j]])
bm.faces.ensure_lookup_table()
inside = [f for f in bm.faces if f.verts[0] in main and radius(f.calc_center_median()) < R_CUT
          and max(radius(v.co) for v in f.verts) < R_CUT + 0.006]
bmesh.ops.delete(bm, geom=inside, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")

uv = bm.loops.layers.uv.active

def planar(co, back):
    u = (co.x - CX) / (2 * A * R_CUT)
    return ((0.5 - u) if back else (0.5 + u), 0.5 + co.z / (2 * B * R_CUT))

def plate(side):
    """Closes one side: from the cut's rim down into a narrow groove, up onto a flat, very slightly crowned plate."""
    back = side > 0
    edge = [e for e in bm.edges if e.is_boundary and all(abs(radius(v.co) - R_CUT) < 0.012 and v.co.y * side > 0 for v in e.verts)]
    verts = {v for e in edge for v in e.verts}
    ring = sorted(verts, key=lambda v: math.atan2(v.co.z / B, (v.co.x - CX) / A))
    ang = [math.atan2(v.co.z / B, (v.co.x - CX) / A) for v in ring]
    for v, t in zip(ring, ang):                       # the cut's own points, made exact: one smooth oval
        v.co.x = CX + A * R_CUT * math.cos(t)
        v.co.z = B * R_CUT * math.sin(t)
        v.co.y = side * (0.0425 if not back else 0.040)
    n = 40
    steps = ([(0.845, 0.0385), (0.822, 0.0485), (0.60, 0.0492), (0.30, 0.0498)] if not back
             else [(0.845, 0.0385), (0.822, 0.0450), (0.60, 0.0455), (0.30, 0.0458)])
    rings = []
    for r, depth in steps:
        rings.append([bm.verts.new((CX + A * r * math.cos(2 * math.pi * k / n - math.pi), side * depth, B * r * math.sin(2 * math.pi * k / n - math.pi))) for k in range(n)])
    centre = bm.verts.new((CX, side * (0.050 if not back else 0.046), 0))
    faces = []

    def tri(a, b, c):
        if len({a, b, c}) < 3:
            return
        nrm = (b.co - a.co).cross(c.co - a.co)
        if nrm.y * side < 0:
            b, c = c, b
        f = bm.faces.get((a, b, c)) or bm.faces.new((a, b, c))
        faces.append(f)

    # zip the irregular cut ring to the first regular ring by angle
    outer_ang = ang
    inner = rings[0]
    inner_ang = [2 * math.pi * k / n - math.pi for k in range(n)]
    i = j = 0
    no, ni = len(ring), n
    while i < no or j < ni:
        next_o = outer_ang[(i + 1) % no] + (2 * math.pi if i + 1 >= no else 0)
        next_i = inner_ang[(j + 1) % ni] + (2 * math.pi if j + 1 >= ni else 0)
        if j >= ni or (i < no and next_o <= next_i):
            tri(ring[i % no], ring[(i + 1) % no], inner[j % ni])
            i += 1
        else:
            tri(ring[i % no], inner[(j + 1) % ni], inner[j % ni])
            j += 1
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(n):
            tri(r0[k], r0[(k + 1) % n], r1[(k + 1) % n])
            tri(r0[k], r1[(k + 1) % n], r1[k])
    for k in range(n):
        tri(rings[-1][k], rings[-1][(k + 1) % n], centre)
    for f in faces:
        f.material_index = 2 if back else 1
        f.smooth = False
        for lp in f.loops:
            lp[uv].uv = planar(lp.vert.co, back)

plate(-1)
plate(1)

def close_holes():
    """Caps every opening left: Meshy's small holes in the shell, the open ends of the belt loop's arms, any sliver along the cut."""
    open_edges = [e for e in bm.edges if e.is_boundary]
    if not open_edges:
        return
    made = bmesh.ops.holes_fill(bm, edges=open_edges, sides=48).get("faces", [])
    for f in made:
        f.normal_update()
        for lp in f.loops:                         # each corner takes the paint of a neighbouring face
            other = next((l for l in lp.vert.link_loops if l.face not in made), None)
            if other:
                lp[uv].uv = other[uv].uv
                f.material_index = other.face.material_index
    bmesh.ops.recalc_face_normals(bm, faces=made)

close_holes()
for _ in range(3):                                 # slivers left where the cut met an old point: weld them shut, then cap
    bmesh.ops.remove_doubles(bm, verts=list({v for e in bm.edges if not e.is_manifold for v in e.verts}), dist=0.007)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    for e in [e for e in bm.edges if e.is_boundary]:
        if e.is_valid and len(e.link_faces) == 1:
            for v in e.verts:
                other = [x for x in v.link_edges if x != e and x.is_boundary]
                if other:
                    a, b, c = e.other_vert(v), v, other[0].other_vert(v)
                    if a != c and not bm.faces.get((a, b, c)):
                        f = bm.faces.new((a, b, c))
                        src = e.link_faces[0] if e.link_faces[0] != f else e.link_faces[1]
                        f.material_index = src.material_index
                        for lp in f.loops:
                            o = next((l for l in lp.vert.link_loops if l.face != f), None)
                            if o:
                                lp[uv].uv = o[uv].uv
                        break
    close_holes()
# whatever sliver is left open gets a fan to its middle
while True:
    open_edges = [e for e in bm.edges if e.is_boundary]
    if not open_edges:
        break
    pts = {v for e in open_edges for v in e.verts}
    done = 0
    for e in open_edges:
        if not e.is_valid or len(e.link_loops) != 1:
            continue
        lp = e.link_loops[0]
        a, b = lp.vert, lp.link_loop_next.vert
        near = [v for v in pts if v not in (a, b) and (v.co - (a.co + b.co) / 2).length < 0.08]
        if not near:
            continue
        c = min(near, key=lambda v: (v.co - (a.co + b.co) / 2).length)
        if bm.faces.get((b, a, c)):
            continue
        ua, ub = lp[uv].uv.copy(), lp.link_loop_next[uv].uv.copy()
        f = bm.faces.new((b, a, c))
        f.material_index = lp.face.material_index
        f.loops[0][uv].uv, f.loops[1][uv].uv, f.loops[2][uv].uv = ub, ua, (ua + ub) / 2
        done += 1
        break
    if not done:
        break

# slivers folded back on themselves where the cut met the rim come out (the floor below fills their place)
bm.normal_update()
folded = [f for f in bm.faces if abs(f.calc_center_median().y) > 0.03 and 0.78 < radius(f.calc_center_median()) < 0.92
          and f.normal.y * (1 if f.calc_center_median().y > 0 else -1) < -0.3 and f.calc_area() < 0.0008]
bmesh.ops.delete(bm, geom=folded, context="FACES_ONLY")
print("FOLDED", len(folded))

# a floor under the groove, so a folded sliver where the cut met the rim shows metal, never daylight
for side, mat in ((-1, 1), (1, 2)):
    depth = side * 0.034
    rings = [[bm.verts.new((CX + A * r * math.cos(2 * math.pi * k / 40), depth, B * r * math.sin(2 * math.pi * k / 40))) for k in range(40)] for r in (0.80, 0.895)]
    for k in range(40):
        f = bm.faces.new((rings[0][k], rings[0][(k + 1) % 40], rings[1][(k + 1) % 40], rings[1][k]))
        f.normal_update()
        if f.normal.y * side < 0:
            f.normal_flip()
        f.material_index = mat
        for lp in f.loops:
            lp[uv].uv = (0.012, 0.5)

# a hook stud on the back, opposite the loop: what the belt's other end catches on
hull = bm                                  # the stud goes into its own mesh, so the bench can take it off
stud_bm = bmesh.new()
stud_uv = stud_bm.loops.layers.uv.new(uv.name)

def drum(centre_x, y0, y1, r0, r1, sides=8, shaded=False):
    bm, uv = stud_bm, stud_uv
    low = [bm.verts.new((centre_x + r0 * math.cos(2 * math.pi * k / sides), y0, r0 * math.sin(2 * math.pi * k / sides))) for k in range(sides)]
    high = [bm.verts.new((centre_x + r1 * math.cos(2 * math.pi * k / sides), y1, r1 * math.sin(2 * math.pi * k / sides))) for k in range(sides)]
    faces = [bm.faces.new((low[k], high[k], high[(k + 1) % sides], low[(k + 1) % sides])) for k in range(sides)]
    faces.append(bm.faces.new(high))
    faces.append(bm.faces.new(low))
    for f in faces:
        f.normal_update()
        c = f.calc_center_median()
        out = c - Vector((centre_x, (y0 + y1) / 2, 0))        # a convex solid: outward is away from its middle
        if f.normal.dot(out) < 0:
            f.normal_flip()
        f.material_index = 2
        f.smooth = False
        for lp in f.loops:                       # a plain patch of the back's texture, above its stamp
            lp[uv].uv = ((0.03, 0.03) if shaded and abs(f.normal.y) < 0.5      # the neck: the dark of the groove
                         else (0.5 + (lp.vert.co.x - centre_x) * 1.4, 0.80 + lp.vert.co.z * 1.4))

stud_x = CX - A * 0.60
drum(stud_x, 0.0448, 0.0560, 0.019, 0.016, shaded=True)
drum(stud_x, 0.0545, 0.0615, 0.034, 0.025)

bm.to_mesh(me)
bm.free()
me.update()
stud_me = bpy.data.meshes.new("Stud")
for m in me.materials:
    stud_me.materials.append(m)
stud_bm.to_mesh(stud_me)
stud_bm.free()
stud = bpy.data.objects.new("Stud", stud_me)
bpy.context.scene.collection.objects.link(stud)
# the imported normals say nothing about the new faces: drop them, and keep creases sharp
if "custom_normal" in me.attributes:
    me.attributes.remove(me.attributes["custom_normal"])
me.set_sharp_from_angle(angle=math.radians(38))
me.update()

# two turquoise stones in silver-coloured bezels, a separate object (shown only on the variant that has them)
def stone(name, x, z, rx, rz):
    g = bmesh.new()
    sides = 10
    layers = [(1.28, 0.0488, 1), (1.22, 0.0535, 1), (1.0, 0.0545, 0), (0.78, 0.0595, 0), (0.40, 0.0625, 0)]
    rings = [[g.verts.new((x + rx * s * math.cos(2 * math.pi * k / sides), -d, z + rz * s * math.sin(2 * math.pi * k / sides))) for k in range(sides)] for s, d, _m in layers]
    tip = g.verts.new((x - rx * 0.1, -0.0632, z + rz * 0.1))
    layer = g.loops.layers.uv.new("UVMap")
    made = []
    for li in range(len(rings) - 1):
        for k in range(sides):
            f = g.faces.new((rings[li][k], rings[li][(k + 1) % sides], rings[li + 1][(k + 1) % sides], rings[li + 1][k]))
            f.material_index = 0 if li >= 2 else 1
            made.append(f)
    for k in range(sides):
        f = g.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], tip))
        f.material_index = 0
        made.append(f)
    for f in made:
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
        for lp in f.loops:
            lp[layer].uv = (0.5 + (lp.vert.co.x - x) / (rx * 2.7), 0.5 + (lp.vert.co.z - z) / (rz * 2.7))
    m = bpy.data.meshes.new(name)
    g.to_mesh(m)
    g.free()
    return m

def part_of(source, name, keep_material):
    """The faces of a stone's mesh with one of its materials, as their own mesh."""
    m = source.copy()
    m.name = name
    g = bmesh.new()
    g.from_mesh(m)
    bmesh.ops.delete(g, geom=[f for f in g.faces if f.material_index != keep_material], context="FACES")
    bmesh.ops.delete(g, geom=[v for v in g.verts if not v.link_faces], context="VERTS")
    g.to_mesh(m)
    g.free()
    return m

def socket(mesh, x, z, rx, rz):
    """The dark seat inside a bezel, seen when its stone is gone."""
    g = bmesh.new()
    g.from_mesh(mesh)
    layer = g.loops.layers.uv.active
    ring = [g.verts.new((x + rx * 1.02 * math.cos(2 * math.pi * k / 10), -0.0538, z + rz * 1.02 * math.sin(2 * math.pi * k / 10))) for k in range(10)]
    f = g.faces.new(ring)
    f.normal_update()
    if f.normal.y > 0:
        f.normal_flip()
    f.material_index = 2
    g.to_mesh(mesh)
    g.free()

turq = bpy.data.materials.new("Turquoise")
bezel = bpy.data.materials.new("Bezel")
dark = bpy.data.materials.new("Socket")
stones = []
for i, sx in enumerate([-1, 1]):
    at = CX + sx * A * 0.665
    whole = stone("Stone%d" % i, at, 0.0, 0.030, 0.042)
    whole.materials.append(turq)
    whole.materials.append(bezel)
    seat = part_of(whole, "Bezel%d" % i, 1)
    seat.materials.append(dark)
    socket(seat, at, 0.0, 0.030, 0.042)
    for name, mesh in (("Gem%d" % i, part_of(whole, "Gem%d" % i, 0)), ("Bezel%d" % i, seat)):
        o = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(o)
        stones.append(o)

# lay it flat on its back, face up (Blender +Z, Godot +Y), the top of the picture away from the viewer
turn = Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation((-CX, 0, 0))
for o in [ob, stud] + stones:
    world = o.matrix_world.copy()
    o.data.transform(turn @ world)
    o.matrix_world = Matrix.Identity(4)
    o.data.update()

# the .blend keeps the painted atlas on Body; the game's GLB carries no images (the variants' textures are applied in Godot)
os.makedirs(os.path.dirname(BLEND), exist_ok=True)
os.makedirs(os.path.dirname(GLB), exist_ok=True)
for img in bpy.data.images:
    if img.size[0] > 512:
        img.scale(512, 512)
        img.pack()
bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_image_format="NONE", export_yup=True)

check = bmesh.new()
check.from_mesh(me)
print("TRIS", sum(len(f.verts) - 2 for f in check.faces), "boundary", sum(1 for e in check.edges if e.is_boundary),
      "nonmanifold", sum(1 for e in check.edges if not e.is_manifold and not e.is_boundary))
