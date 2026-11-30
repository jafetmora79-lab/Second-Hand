"""Corrects the revolver, canteen, sheriff's badge and flask Meshy models (the buckle has its own script, build_buckle.py).

blender -b --factory-startup -P tools/frontier/build_models.py [-- revolver canteen flask sheriff_badge]

Writes assets/frontier/<kind>/<kind>.glb (no embedded pictures), art_src/frontier/blend/<kind>.blend, and
art_src/frontier/geo/<kind>.npz: every triangle's place in the model (before it is laid down), its atlas UVs and which part
it belongs to, from which frontier_textures.py paints each variant's atlas.

revolver  small open edges capped; laid flat on its left side, resting where it would really settle.
canteen   open edges capped.
flask     the longhorn, flourishes and stars modelled on BOTH faces are separate shells over a whole body: the back ones are
          removed, the front ones become the object "Emblem" (shown only on the longhorn variant).
badge     the lettering modelled into the front and the two stray posts on the back are pressed flat; the loose arcs and the
          sliver on the back are removed; a hinged pin with a catch is added; laid face up.
"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "art_src", "frontier", "meshy")
BLEND = os.path.join(ROOT, "art_src", "frontier", "blend")
GEO = os.path.join(ROOT, "art_src", "frontier", "geo")

def islands(bm):
    left = set(bm.faces)
    out = []
    while left:
        f = left.pop()
        stack, comp = [f], [f]
        while stack:
            for v in stack.pop().verts:
                for g in v.link_faces:
                    if g in left:
                        left.remove(g)
                        stack.append(g)
                        comp.append(g)
        out.append(comp)
    return sorted(out, key=len, reverse=True)

def box(faces):
    co = np.array([v.co for f in faces for v in f.verts])
    return co.min(0), co.max(0)

def close_holes(bm):
    uv = bm.loops.layers.uv.active
    edges = [e for e in bm.edges if e.is_boundary]
    if not edges:
        return
    made = set(bmesh.ops.holes_fill(bm, edges=edges, sides=64).get("faces", []))
    for f in made:
        for lp in f.loops:
            other = next((l for l in lp.vert.link_loops if l.face not in made), None)
            if other:
                lp[uv].uv = other[uv].uv
    bmesh.ops.recalc_face_normals(bm, faces=list(made))

def seal(bm):
    """Closes whatever is still open: every ragged rim gets a fan to its middle, wound to face the same way as its neighbours."""
    uv = bm.loops.layers.uv.active
    left = {e for e in bm.edges if e.is_boundary}
    made = 0
    while left:
        stack = [left.pop()]
        group = [stack[0]]
        while stack:
            e = stack.pop()
            for v in e.verts:
                for f in list(v.link_edges):
                    if f in left:
                        left.remove(f)
                        stack.append(f)
                        group.append(f)
        pts = {v for e in group for v in e.verts}
        if len(pts) < 3:
            continue
        middle = bm.verts.new(sum((v.co for v in pts), Vector()) / len(pts))
        plain = group[0].link_loops[0][uv].uv.copy()                ## one tone for the whole cap: no smeared paint
        for e in group:
            if not e.is_valid or len(e.link_loops) != 1:
                continue
            lp = e.link_loops[0]
            a, b = lp.vert, lp.link_loop_next.vert
            if bm.faces.get((b, a, middle)):
                continue
            src = lp.face
            f = bm.faces.new((b, a, middle))
            f.material_index = src.material_index
            f.smooth = False
            for corner in f.loops:
                corner[uv].uv = plain
            made += 1
    return made

def flat_foot(bm):
    """The canteen's underside was deeply dished, and read as a hole: its hollow is brought down to a shallow, flat foot."""
    moved = 0
    for v in {v for f in islands(bm)[0] for v in f.verts}:
        x, y, z = v.co
        if z < -0.36 and (x / 0.17) ** 2 + (y / 0.16) ** 2 < 1.0 and z > -0.452:
            v.co.z = -0.452
            moved += 1
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-4)
    print("FOOT", moved)

def torn_strap(strap):
    """The strap as it arrives: worn through low in its loop, hanging by a thread, the ends frayed. The mesh stays closed."""
    torn = strap.copy()
    torn.data = strap.data.copy()
    torn.name = "StrapTorn"
    bpy.context.scene.collection.objects.link(torn)
    bm = bmesh.new()
    bm.from_mesh(torn.data)
    for z in (-0.20, -0.17, -0.105, -0.075):
        near = [f for f in bm.faces if f.calc_center_median().x < -0.31]
        geom = near + list({e for f in near for e in f.edges}) + list({v for f in near for v in f.verts})
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1), dist=1e-5)
    band = [v for v in bm.verts if v.co.x < -0.31 and -0.185 < v.co.z < -0.09]
    made = [v.co.copy() for v in band]
    for v, was in zip(band, made):
        near = [u for u in made if (u.x - was.x) ** 2 + (u.y - was.y) ** 2 < 0.05 ** 2]      ## this limb of the loop only
        mid = sum(near, Vector()) / len(near)
        k = 0.12 if -0.175 < was.z < -0.10 else 0.55
        v.co.x = mid.x + (was.x - mid.x) * k
        v.co.y = mid.y + (was.y - mid.y) * k
    for v in bm.verts:
        if v.co.x < -0.31 and (abs(v.co.z + 0.20) < 0.004 or abs(v.co.z + 0.075) < 0.004):
            v.co.z += 0.016 * math.sin(v.co.y * 260 + v.co.x * 190)          ## frayed
    for v in bm.verts:
        if v.co.x < -0.31 and v.co.z < -0.12:
            k = max(0.0, min((-0.12 - v.co.z) / 0.16, 1.0))
            v.co.x -= 0.03 * math.sin(k * math.pi)                           ## sagging away from the body
    bm.to_mesh(torn.data)
    bm.free()
    print("PART StrapTorn", len(torn.data.polygons))
    return torn

# ---------------------------------------------------------------- the badge

FRONT, BACK = 0.0485, 0.0350          ## the plates' depths (front toward -Y), as measured on the Meshy shell

def star_outline(shrink):
    """The six-pointed star's outline, pulled in by `shrink` of its size. Tips at 90 + 60k degrees (under the balls)."""
    pts = []
    for k in range(12):
        a = 90 + 30 * k
        r = 0.425 if k % 2 == 0 else (0.275 if a % 180 == 0 else 0.255)
        pts.append((r * (1 - shrink) * math.cos(math.radians(a)), r * (1 - shrink) * math.sin(math.radians(a))))
    return pts

def fix_badge(ob, bm):
    """The Meshy shell (lettering and posts modelled into it, many openings) is replaced by a clean bevelled star plate of the
    same outline; the six ball tips stay."""
    parts = islands(bm)
    for p in parts:
        lo, hi = box(p)
        if p is parts[0] or len(p) < 90:
            bmesh.ops.delete(bm, geom=p, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    profile = [(0.085, -FRONT), (0.072, -FRONT - 0.004), (0.045, -FRONT), (0.0, -0.030), (0.0, 0.022), (0.05, BACK)]
    rings = [[bm.verts.new((x, y, z)) for x, z in star_outline(shrink)] for shrink, y in profile]
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(12):
            faces.append(bm.faces.new((r0[k], r0[(k + 1) % 12], r1[(k + 1) % 12], r1[k])))
    for ring, y in ((rings[0], -FRONT), (rings[-1], BACK)):
        mid = bm.verts.new((0, y, 0))
        for k in range(12):
            faces.append(bm.faces.new((ring[k], ring[(k + 1) % 12], mid)))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    for f in faces:
        f.material_index = 0
        f.smooth = False
    seal(bm)
    # a clean line across the top point, where it creases when bent
    geom = list(bm.faces) + list(bm.edges) + list(bm.verts)
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0.27), plane_no=(0, 0, 1), dist=1e-5)
    return {1: BACK}

def add_pin(ob, back_y):
    """A hinge, a pin bar and a catch on the back: material 'Pin', its own small planar texture."""
    pin_mat = bpy.data.materials.new("Pin")
    ob.data.materials.append(pin_mat)
    index = len(ob.data.materials) - 1
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active

    def solid(points_a, points_b):
        a = [bm.verts.new(p) for p in points_a]
        b = [bm.verts.new(p) for p in points_b]
        n = len(a)
        faces = [bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])) for k in range(n)]
        faces += [bm.faces.new(a), bm.faces.new(b)]
        bmesh.ops.recalc_face_normals(bm, faces=faces)
        for f in faces:
            f.material_index = index
            f.smooth = False
            for lp in f.loops:
                lp[uv].uv = (0.5 + lp.vert.co.x, 0.5 + lp.vert.co.z * 3 + lp.vert.co.y)

    def block(cx, w, h, d0, d1):
        solid([(cx - w, d0, -h), (cx + w, d0, -h), (cx + w, d0, h), (cx - w, d0, h)],
              [(cx - w * 0.8, d1, -h * 0.8), (cx + w * 0.8, d1, -h * 0.8), (cx + w * 0.8, d1, h * 0.8), (cx - w * 0.8, d1, h * 0.8)])

    def rod(x0, x1, y, z, r0, r1):
        ring = lambda x, r: [(x, y + r * math.cos(2 * math.pi * k / 7), z + r * math.sin(2 * math.pi * k / 7)) for k in range(7)]
        solid(ring(x0, r0), ring(x1, r1))

    y = back_y
    block(-0.175, 0.030, 0.030, y - 0.003, y + 0.020)       ## hinge
    block(0.175, 0.026, 0.026, y - 0.003, y + 0.012)        ## catch
    block(0.196, 0.008, 0.026, y + 0.008, y + 0.028)        ## the catch's turned-over lip
    rod(-0.175, 0.170, y + 0.019, 0.0, 0.0085, 0.0085)      ## the pin
    rod(0.170, 0.225, y + 0.019, 0.0, 0.0085, 0.0008)       ## its point
    bm.to_mesh(ob.data)
    bm.free()

# ---------------------------------------------------------------- parts the bench works on

def split(ob, name, pick):
    """The faces `pick` chooses become their own object `name` (same paint, same UVs); both openings are capped."""
    part = ob.copy()
    part.data = ob.data.copy()
    part.name = name
    bpy.context.scene.collection.objects.link(part)
    for target, keep in ((part, True), (ob, False)):
        bm = bmesh.new()
        bm.from_mesh(target.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if pick(f) != keep], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        if len(bm.faces):
            seal(bm)
        bm.to_mesh(target.data)
        bm.free()
    print("PART", name, len(part.data.polygons))
    return part

def canteen_parts(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    strap, cap = set(), set()
    for comp in islands(bm):
        lo, hi = box(comp)
        if lo[0] < -0.40 and len(comp) > 400:                           ## the shoulder strap's loop
            strap.update(f.index for f in comp)
        elif hi[2] > 0.40 and lo[0] > 0.13 and lo[2] > 0.36:            ## the chain links that hang on the cap
            cap.update(f.index for f in comp)
    for f in bm.faces:
        c = f.calc_center_median()
        if c.z > 0.372 and abs(c.x) < 0.135 and abs(c.y) < 0.135:
            cap.add(f.index)
    bm.free()
    return strap, cap

def make_parts(kind, ob):
    out = []
    if kind == "canteen":
        strap, cap = canteen_parts(ob)
        mesh_index = {p.index: (p.index in strap, p.index in cap) for p in ob.data.polygons}
        ## (indices shift as faces leave, so each part is chosen by place, from the centres noted now)
        where = lambda ids: {tuple(round(c, 5) for c in ob.data.polygons[i].center) for i in ids}
        strap_at, cap_at = where(strap), where(cap)
        at = lambda f: tuple(round(c, 5) for c in f.calc_center_median())
        out.append(split(ob, "Strap", lambda f: at(f) in strap_at))
        out.append(split(ob, "Cap", lambda f: at(f) in cap_at))
    elif kind == "flask":
        out.append(split(ob, "Cap", lambda f: f.calc_center_median().z > 0.397 and -0.10 < f.calc_center_median().x < 0.20))
    elif kind == "sheriff_badge":
        ## whole solids, never single faces: the rod and its point are the bar, the blocks stay as the mount
        pin = ob.data.materials.find("Pin")
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bars, mounts = set(), set()
        for comp in islands(bm):
            if comp[0].material_index != pin:
                continue
            lo, hi = box(comp)
            long = hi[0] - lo[0] > 0.04
            (bars if long else mounts).update(tuple(round(c, 5) for c in f.calc_center_median()) for f in comp)
        bm.free()
        at = lambda f: tuple(round(c, 5) for c in f.calc_center_median())
        out.append(split_open(ob, "PinBar", lambda f: f.material_index == pin and at(f) in bars))
        out.append(split_open(ob, "PinMount", lambda f: f.material_index == pin))
    return out

def split_open(ob, name, pick):
    """As split, for parts that are closed solids already (no caps needed)."""
    part = ob.copy()
    part.data = ob.data.copy()
    part.name = name
    bpy.context.scene.collection.objects.link(part)
    for target, keep in ((part, True), (ob, False)):
        bm = bmesh.new()
        bm.from_mesh(target.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if pick(f) != keep], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        seal(bm)
        bm.to_mesh(target.data)
        bm.free()
    print("PART", name, len(part.data.polygons))
    return part

# ---------------------------------------------------------------- settling a flat piece

def settle(objs):
    """Tilts a piece lying on its back so that it rests on three real points under its middle."""
    pts = [v.co.copy() for o in objs for v in o.data.vertices]
    hull = bmesh.new()
    for p in pts:
        hull.verts.new(p)
    res = bmesh.ops.convex_hull(hull, input=list(hull.verts))
    centre = sum(pts, Vector()) / len(pts)
    best = None
    for f in [g for g in res["geom"] if isinstance(g, bmesh.types.BMFace)]:
        f.normal_update()
        n = f.normal
        if f.calc_center_median().z > centre.z:
            continue
        if n.z > 0:
            n = -n
        if n.z > -0.9:
            continue
        v = [l.vert.co for l in f.loops]
        # is the point straight under the middle (along n) inside this face?
        t = (v[0] - centre).dot(n) / n.dot(n)
        p = centre + n * t
        s = [(v[(i + 1) % 3] - v[i]).cross(p - v[i]).dot(f.normal) for i in range(3)]
        if all(x >= -1e-7 for x in s) or all(x <= 1e-7 for x in s):
            best = n.copy()
            break
    hull.free()
    if best is None:
        print("settle: stays flat")
        return
    turn = best.rotation_difference(Vector((0, 0, -1))).to_matrix().to_4x4()
    print("settle tilt degrees", round(math.degrees(best.angle(Vector((0, 0, -1)))), 2))
    for o in objs:
        o.data.transform(turn)

# ----------------------------------------------------------------

def dump(kind, objs):
    P, U, part, nrm = [], [], [], []
    for o in objs:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        uv = bm.loops.layers.uv.active
        for i, comp in enumerate(islands(bm)):
            for f in comp:
                if o.data.materials[f.material_index].name != "Body":
                    continue
                f.normal_update()
                P.append([l.vert.co[:] for l in f.loops])
                U.append([l[uv].uv[:] for l in f.loops])
                nrm.append(f.normal[:])
                part.append(100 if o.name == "Emblem" else i)
        bm.free()
    os.makedirs(GEO, exist_ok=True)
    np.savez_compressed(os.path.join(GEO, kind + ".npz"), P=np.array(P, np.float32), U=np.array(U, np.float32),
                        N=np.array(nrm, np.float32), part=np.array(part, np.int32))

def build(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, kind + "_texture.glb"))
    ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    ob.name = kind
    ob.data.materials[0].name = "Body"
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    objs = [ob]
    plates = None
    if kind == "flask":
        relief = []
        for p in islands(bm)[1:]:
            lo, hi = box(p)
            if abs(lo[1] + hi[1]) / 2 > 0.09 and hi[2] < 0.2:
                relief.append((p, (lo[1] + hi[1]) / 2 < 0))
        front = ob.copy()
        front.data = ob.data.copy()
        front.name = "Emblem"
        keep = bm.copy()
        bmesh.ops.delete(bm, geom=[f for p, _ in relief for f in p], context="FACES")
        keep_faces = []
        for p in islands(keep):
            lo, hi = box(p)
            if len(p) < 900 and (lo[1] + hi[1]) / 2 < -0.09 and hi[2] < 0.2:
                keep_faces += p
        bmesh.ops.delete(keep, geom=[f for f in keep.faces if f not in set(keep_faces)], context="FACES")
        keep.to_mesh(front.data)
        keep.free()
        bpy.context.scene.collection.objects.link(front)
        objs.append(front)
        print("FLASK relief shells removed", len(relief), "emblem faces", len(front.data.polygons))
        close_holes(bm)
    elif kind == "sheriff_badge":
        plates = fix_badge(ob, bm)
    else:
        close_holes(bm)
    if kind == "canteen":
        flat_foot(bm)
    if kind != "sheriff_badge":
        seal(bm)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    left = sum(1 for e in bm.edges if e.is_boundary)
    bm.to_mesh(ob.data)
    bm.free()
    if kind == "sheriff_badge":
        if "custom_normal" in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes["custom_normal"])
        ob.data.set_sharp_from_angle(angle=math.radians(40))
        add_pin(ob, plates[1])
        # a fresh atlas for the new plate and the balls (their paint is made from each point's place on the badge)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="DESELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        for f in ob.data.polygons:
            f.select = ob.data.materials[f.material_index].name == "Body"
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.006)
        bpy.ops.object.mode_set(mode="OBJECT")
    ob.data.update()
    parts = make_parts(kind, ob)
    objs += parts
    dump(kind, objs)
    if kind == "canteen":
        objs.append(torn_strap(next(p for p in parts if p.name.startswith("Strap"))))
    if kind in ("revolver", "sheriff_badge"):                ## lie flat, the front face up (Godot +Y)
        for o in objs:
            o.data.transform(Matrix.Rotation(math.radians(-90), 4, "X"))
        settle(objs)
    for img in bpy.data.images:
        if img.size[0] > 1024:
            img.scale(1024, 1024)
            img.pack()
    os.makedirs(BLEND, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, kind + ".blend"), compress=True)
    out = os.path.join(ROOT, "assets", "frontier", kind)
    os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, kind + ".glb"), export_format="GLB", export_image_format="NONE", export_yup=True)
    print("BUILT", kind, "tris", sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons), "open edges left", left)

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for k in wanted or ["revolver", "canteen", "flask", "sheriff_badge"]:
    build(k)
