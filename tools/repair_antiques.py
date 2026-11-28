"""Mechanical repairs to two Meshy antiques, rebuilt as real parts instead of patched over.

Compass (from tools/source_models/compass_parts_split.glb, what tools/split_items.py makes; copy a fresh one there if that is re-run):
  - The dial. Meshy made the face as a plate covered in thousands of tiny tick fragments, stacked faces and orange blotches in the
    texture (they flicker and look broken). The plate and the ticks go; one flat disc takes their place, with its own pixel-art face
    (aged cream, a tick every 5 degrees, longer every 30, N E S W with a red N where the needle's red end points). Meshy's raised
    compass rose, needle and pivot stay on top of it.
  - The lid. Meshy's lid is a smaller octagon than the body and hinged so it shut shifted back and tilted. Its half of the hinge block
    stays (it turns about the pin with it); its face is replaced by a cap cut to the body's own outline, modelled shut (resting on the
    bezel, a skirt down to the wall top, a thin even seam, no skirt at the hinge side), then swung open about the hinge pin, so the
    game's swing closes it exactly onto the body.
Camera (from tools/source_models/camera_meshy.glb):
  - The lens. Meshy's lens is a stack of loose rings (a grey rim showing round the engraved ring, ragged edges). They go; one
    assembly takes their place on the same axis: a mounting flange on the lens board, the barrel, a flat engraved-ring face exactly
    the size of the ring artwork (the variant's engraving is laid on it by scripts/marks.gd), the inner barrel and recessed glass.
All the new parts are textured from the model's own atlas (its brass, its dark metal, its glass), except the dial's face.
Music box (from tools/source_models/music_box_parts_split.glb, what tools/split_items.py makes): its drum, the part that turns
  while it plays, was three overlapping copies of a cylinder with a fin along its top and needles out of one end; it's one clean
  pinned cylinder on the same axis now. The old drum's leftovers in the box (a sheet behind it, collars through it), the needle-
  thin shards across the mechanism, a slanted sheet over the back rim, a plate across the back and a stray triangle go.
Monitor (from tools/source_models/monitor_meshy.glb): the glass behind the game's own screen is painted the dark of a picture tube's
  edge, so the corner where the bezel's opening is squarer than the screen's outline no longer shows Meshy's light grey glass.
Writes assets/items/compass_parts.glb + .json, music_box_parts.glb + .json, assets/items/camera.glb and assets/shop/monitor.glb, and prints the lens centre for
items.gd's "at" and the engraving's width for its "w".
Run:  blender -b -P tools/repair_antiques.py
"""
import bpy, bmesh, json, math, os
from mathutils import Vector, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "source_models")
ITEMS = os.path.join(ROOT, "assets", "items")


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)


def world(o, co):
    return o.matrix_world @ co


def hull2d(pts):
    pts = sorted(set(pts))
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]                                    ## counter-clockwise seen from above


def avg_uv(obj, faces):
    uvl = obj.data.uv_layers.active.data
    s, n = Vector((0, 0)), 0
    for f in faces:
        for i in f.loop_indices:
            s += uvl[i].uv
            n += 1
    return s / max(n, 1)


class Builder:
    """Adds faces to an object (given in world coordinates), each textured from a spot on the object's own atlas."""
    def __init__(self, obj):
        self.obj = obj
        self.bm = bmesh.new()
        self.bm.from_mesh(obj.data)
        self.uv = self.bm.loops.layers.uv.active
        self.inv = obj.matrix_world.inverted()
        self.new = []                                               ## every vertex this builder added

    def face(self, pts, uv0, scale=0.04, axes=None, outward=None, mat=0, uvf=None):
        vs = [self.bm.verts.new(self.inv @ p) for p in pts]
        self.new.extend(vs)
        f = self.bm.faces.new(vs)
        f.material_index = mat
        if outward is not None:
            f.normal_update()
            nw = (self.obj.matrix_world.to_3x3() @ f.normal)
            if nw.dot(outward) < 0:
                f.normal_flip()
        a, b = axes if axes else (Vector((1, 0, 0)), Vector((0, 1, 0)))
        for loop in f.loops:
            q = self.obj.matrix_world @ loop.vert.co
            loop[self.uv].uv = uvf(q) if uvf else uv0 + Vector((q.dot(a), q.dot(b))) * scale
        return f

    def turn(self, mat):
        """Moves everything this builder added by `mat` (world space)."""
        m = self.obj.matrix_world
        for v in self.new:
            v.co = self.inv @ (mat @ (m @ v.co))

    def done(self):
        self.bm.to_mesh(self.obj.data)
        self.bm.free()
        self.obj.data.update()


def islands(obj):
    """The object's connected pieces, as sets of vertex indices."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], set()
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.add(a.index)
            for e in a.link_edges:
                o = e.other_vert(a)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        out.append(comp)
    bm.free()
    return out


def face_uvs(obj, facing):
    """The triangles of the faces whose world normal passes `facing`, as (x, z, u, v) corners, for looking a texture up by position
    across a face that stands in the x-z plane (the compass lid, as Meshy left it open)."""
    m = obj.matrix_world
    uvl = obj.data.uv_layers.active.data
    tris = []
    for f in obj.data.polygons:
        if not facing(m.to_3x3() @ f.normal):
            continue
        cs = [(m @ obj.data.vertices[obj.data.loops[i].vertex_index].co, uvl[i].uv.copy()) for i in f.loop_indices]
        for k in range(1, len(cs) - 1):
            tris.append((cs[0], cs[k], cs[k + 1]))
    return tris


def uv_lookup(tris, x, z):
    """The texture coordinate at (x, z) on the faces in `tris` (the nearest one if it falls between them)."""
    best, best_d = None, 1e9
    for a, b, c in tris:
        ax_, az = a[0].x, a[0].z
        v0 = (b[0].x - ax_, b[0].z - az)
        v1 = (c[0].x - ax_, c[0].z - az)
        v2 = (x - ax_, z - az)
        den = v0[0] * v1[1] - v1[0] * v0[1]
        if abs(den) < 1e-12:
            continue
        s1 = (v2[0] * v1[1] - v1[0] * v2[1]) / den
        s2 = (v0[0] * v2[1] - v2[0] * v0[1]) / den
        s0 = 1 - s1 - s2
        d = max(0.0, -s0, -s1, -s2)
        if d < best_d:
            best_d, best = d, (s0, s1, s2, a, b, c)
            if d == 0.0:
                break
    s0, s1, s2, a, b, c = best
    s0, s1, s2 = max(s0, 0), max(s1, 0), max(s2, 0)
    t = s0 + s1 + s2
    return (a[1] * s0 + b[1] * s1 + c[1] * s2) / t


def delete_faces(obj, test):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    m = obj.matrix_world
    gone = [f for f in bm.faces if test([m @ v.co for v in f.verts], m @ f.calc_center_median())]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(gone)


# ---- the compass ----------------------------------------------------------------------------------------------------------------

GLYPHS = {
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
}


def dial_image(size, north_angle):
    """The dial's face: aged cream, a ring, ticks every 5 degrees (longer every 30, longest at the four points), N E S W reading
    outward with a red N. Pixel art: drawn at `size` and shown with nearest filtering."""
    import random
    rnd = random.Random(7)
    px = [[(0.0, 0.0, 0.0, 0.0)] * size for _ in range(size)]
    c = (size - 1) / 2.0
    R = size / 2.0
    cream = (0.86, 0.80, 0.64)
    ink = (0.16, 0.12, 0.09)
    red = (0.62, 0.12, 0.08)
    for j in range(size):
        for i in range(size):
            dx, dy = i - c, j - c
            r = math.hypot(dx, dy) / R
            if r > 1.0:
                px[j][i] = (cream[0] * 0.8, cream[1] * 0.8, cream[2] * 0.8, 1.0)
                continue
            age = 1.0 - 0.10 * r * r + rnd.uniform(-0.035, 0.035)          ## darker toward the rim, a little uneven
            if rnd.random() < 0.012:
                age -= 0.08                                                 ## the odd foxing spot
            col = tuple(min(1.0, ch * age) for ch in cream)
            if 0.955 < r < 0.985 or 0.80 < r < 0.82:                        ## the printed rings
                col = ink
            px[j][i] = col + (1.0,)
    for k in range(72):                                                     ## ticks: every 5 degrees, from the outer ring inward
        a = north_angle - math.radians(k * 5)
        long = 0.80 if k % 6 == 0 else 0.87
        r = long
        while r < 0.955:
            for w in (-0.5, 0.0, 0.5) if k % 6 == 0 else (0.0,):
                x = c + math.cos(a) * r * R - math.sin(a) * w
                y = c + math.sin(a) * r * R + math.cos(a) * w
                xi, yi = int(round(x)), int(round(y))
                if 0 <= xi < size and 0 <= yi < size:
                    px[yi][xi] = (red if k == 0 else ink) + (1.0,)
            r += 0.5 / R
    scale = max(1, size // 64)
    for k, letter in enumerate("NESW"):                                     ## clockwise from north, seen from above
        a = north_angle - math.radians(90 * k)
        cx, cy = c + math.cos(a) * 0.68 * R, c + math.sin(a) * 0.68 * R
        up = (0.0, 1.0)                                                     ## upright to someone across the counter (the ring toward them)
        right = (1.0, 0.0)
        for row, bits in enumerate(GLYPHS[letter]):
            for col, b in enumerate(bits):
                if b != "1":
                    continue
                for sx in range(scale):
                    for sy in range(scale):
                        gx = (col - 2) * scale + sx - scale / 2.0 + 0.5
                        gy = (3 - row) * scale - sy + scale / 2.0 - 0.5
                        x = cx + right[0] * gx + up[0] * gy
                        y = cy + right[1] * gx + up[1] * gy
                        xi, yi = int(round(x)), int(round(y))
                        if 0 <= xi < size and 0 <= yi < size:
                            px[yi][xi] = (red if letter == "N" else ink) + (1.0,)
    img = bpy.data.images.new("compass_dial", size, size, alpha=False)
    img.pixels = [ch for row in px for p in row for ch in p]               ## (rows bottom to top: j is the image's y)
    img.pack()
    return img


def brass_image(obj, size=64):
    """Pixel-art brass for the new lid: the body's own brass (sampled from its texture where its outer walls are), with the same
    pixel-to-pixel variation, a little darker toward the edges, and the odd scratch."""
    import random
    me = obj.data
    img = None
    for mt in me.materials:
        if mt and mt.use_nodes:
            for nd in mt.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image:
                    img = nd.image
    w, h = img.size
    pix = list(img.pixels)
    uvl = me.uv_layers.active.data
    m = obj.matrix_world
    cols = []
    for f in me.polygons:
        nw = m.to_3x3() @ f.normal
        if nw.z > 0.8 and (m @ f.center).z > -0.19 and math.hypot((m @ f.center).x, (m @ f.center).y - 0.04) > 0.25:   ## the bezel's top: lit like the lid
            for i in f.loop_indices:
                u, v = uvl[i].uv
                x, y = min(w - 1, max(0, int(u * w))), min(h - 1, max(0, int(v * h)))
                k = (y * w + x) * 4
                cols.append(pix[k:k + 3])
    cols.sort(key=lambda c: sum(c))
    mid = cols[len(cols) // 2]                                               ## the bezel's typical brass
    rnd = random.Random(11)
    out = []
    c = (size - 1) / 2.0
    blot = {}
    for j in range(size):
        for i in range(size):
            key = (i // 3, j // 3)                                           ## soft blotches a few pixels wide, like the body's patina
            if key not in blot:
                blot[key] = rnd.uniform(-0.07, 0.07)
            edge = max(abs(i - c), abs(j - c)) / c
            k = 1.0 + blot[key] + rnd.uniform(-0.025, 0.025) - 0.16 * max(0.0, edge - 0.7) / 0.3
            out.extend([min(1.0, ch * k) for ch in mid] + [1.0])
    for _ in range(6):                                                       ## a few scratches
        x, y = rnd.uniform(8, size - 8), rnd.uniform(8, size - 8)
        a = rnd.uniform(0, math.pi)
        for t in range(rnd.randint(4, 10)):
            xi, yi = int(x + math.cos(a) * t), int(y + math.sin(a) * t)
            if 0 <= xi < size and 0 <= yi < size:
                q = (yi * size + xi) * 4
                out[q:q + 3] = [min(1.0, ch * 1.25) for ch in out[q:q + 3]]
    im = bpy.data.images.new("compass_lid_brass", size, size, alpha=False)
    im.pixels = out
    im.pack()
    return im


def pixel_material(name, img, rough):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"                                            ## pixel art: nearest filtering in the game too
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = 0.0                              ## like the body: its shine is painted into its texture
    return mat


def flat_image(name, size, base, spread, highlight=None):
    """A small pixel-art texture: `base` with blotchy variation, and optionally a soft highlight (a glass's reflection) at
    `highlight` = (x, y, radius) in texture fractions."""
    import random
    import zlib
    rnd = random.Random(zlib.crc32(name.encode()))                          ## the same texture every run
    out = []
    blot = {}
    for j in range(size):
        for i in range(size):
            key = (i // 2, j // 2)
            if key not in blot:
                blot[key] = rnd.uniform(-spread, spread)
            col = [min(1.0, max(0.0, ch * (1.0 + blot[key]))) for ch in base]
            if highlight:
                d = math.hypot(i / size - highlight[0], j / size - highlight[1]) / highlight[2]
                if d < 1.0:
                    col = [ch + (0.75 - ch) * (1.0 - d) ** 2 for ch in col]
            out.extend(col + [1.0])
    im = bpy.data.images.new(name, size, size, alpha=False)
    im.pixels = out
    im.pack()
    return im


def compass():
    load(os.path.join(SRC, "compass_parts_split.glb"))
    body = bpy.data.objects["Body"]
    lid = bpy.data.objects["Lid"]
    with open(os.path.join(SRC, "compass_parts_split.json")) as f:
        data = json.load(f)
    pg = data["Lid"]["pivot"]
    pivot = Vector((pg[0], -pg[2], pg[1]))                          ## Godot (x, y, z) -> Blender (x, -z, y): the hinge pin's middle
    bv = [world(body, v.co) for v in body.data.vertices]

    # --- the dial
    cap = [v for v in bv if -0.193 < v.z < -0.176 and math.hypot(v.x + 0.002, v.y - 0.04) < 0.03]     ## the needle's pivot cap
    cen = sum(cap, Vector()) / len(cap)
    wall = [math.hypot(v.x - cen.x, v.y - cen.y) for v in bv if -0.20 < v.z < -0.18]
    inner = min(r for r in wall if r > 0.235)                                ## the bezel's inside wall, up by its top: the dial reaches it
    R = inner - 0.002
    Z = -0.2428                                                              ## under the rose's lowest faces, above where the plate was
    def is_dial(pts, c):
        r = math.hypot(c.x - cen.x, c.y - cen.y)
        top = max(p.z for p in pts)
        if r > R + 0.002 or min(p.z for p in pts) < -0.2475:                  ## (only at the dial's height: never the case's bottom)
            return False
        if r > 0.145:
            return top <= -0.2125                                            ## the plate, and Meshy's ring of tick fragments round it
        return top <= -0.2425                                                ## the plate under the rose
    print("compass dial: centre (%.4f, %.4f), radius %.4f, faces removed %d" % (cen.x, cen.y, R, delete_faces(body, is_dial)))
    foot = set()
    for isl in islands(body):                                                ## where Meshy's open lid stood behind the hinge: shut, it juts out
        ps = [world(body, body.data.vertices[i].co) for i in isl]
        if min(p.y for p in ps) > 0.37:
            foot.update(isl)
    bmf = bmesh.new()
    bmf.from_mesh(body.data)
    bmf.verts.ensure_lookup_table()
    gone = [f for f in bmf.faces if all(v.index in foot for v in f.verts)]
    bmesh.ops.delete(bmf, geom=gone, context="FACES")
    bmesh.ops.delete(bmf, geom=[v for v in bmf.verts if not v.link_faces], context="VERTS")
    bmf.to_mesh(body.data)
    bmf.free()
    print("compass body: the old lid's foot removed (%d faces)" % len(gone))
    me = bpy.data.meshes.new("Dial")
    dial = bpy.data.objects.new("Dial", me)
    bpy.context.scene.collection.objects.link(dial)
    north = math.radians(8.0)                                                ## the red end points east of the hinge axis, a little up
    img = dial_image(256, north)
    mat = bpy.data.materials.new("CompassDial")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"                                            ## pixel art: nearest filtering in the game too
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    dial.data.materials.append(mat)
    bm = bmesh.new()
    uvd = bm.loops.layers.uv.new("UVMap")
    n = 64
    ring = [bm.verts.new((cen.x + math.cos(2 * math.pi * k / n) * R, cen.y + math.sin(2 * math.pi * k / n) * R, Z)) for k in range(n)]
    mid = bm.verts.new((cen.x, cen.y, Z))
    for k in range(n):
        f = bm.faces.new((mid, ring[k], ring[(k + 1) % n]))
        for loop in f.loops:
            co = loop.vert.co
            loop[uvd].uv = (0.5 + (co.x - cen.x) / (2 * R), 0.5 + (co.y - cen.y) / (2 * R))
    bm.normal_update()
    for f in bm.faces:
        if f.normal.z < 0:
            f.normal_flip()
    bm.to_mesh(me)
    bm.free()

    # --- the lid: keep its half of the hinge block, replace its face with a cap cut to the body's outline
    lv = [world(lid, v.co) for v in lid.data.vertices]
    me_l = lid.data
    outer_faces = [f for f in me_l.polygons if (lid.matrix_world.to_3x3() @ f.normal).y > 0.7 and 0.0 < world(lid, f.center).z < 0.3]
    inner_faces = [f for f in me_l.polygons if (lid.matrix_world.to_3x3() @ f.normal).y < -0.7 and 0.0 < world(lid, f.center).z < 0.3]
    uv_brass = avg_uv(lid, outer_faces)
    uv_inside = avg_uv(lid, inner_faces)
    tex_out = face_uvs(lid, lambda nw: nw.y > 0.5)                           ## the old face's texture, front and back, to carry over
    tex_in = face_uvs(lid, lambda nw: nw.y < -0.5)
    hinge_half = set()
    for isl in islands(lid):                                                 ## the hinge block's pieces, and nothing of the old face
        ps = [world(lid, lid.data.vertices[i].co) for i in isl]
        if min(p.x for p in ps) > -0.12 and max(p.x for p in ps) < 0.13 and min(p.y for p in ps) > 0.318 and max(p.y for p in ps) < 0.4235 and max(p.z for p in ps) < -0.15:
            hinge_half.update(isl)
    bmc = bmesh.new()
    bmc.from_mesh(lid.data)
    bmc.verts.ensure_lookup_table()
    gone = [f for f in bmc.faces if not all(v.index in hinge_half for v in f.verts)]
    removed = len(gone)
    bmesh.ops.delete(bmc, geom=gone, context="FACES")
    bmesh.ops.delete(bmc, geom=[v for v in bmc.verts if not v.link_faces], context="VERTS")
    bmc.to_mesh(lid.data)
    bmc.free()
    print("compass lid: old face removed (%d faces), hinge half kept (%d faces)" % (removed, len(lid.data.polygons)))
    # the body's outline seen from above, between the ring at the front and the hinge at the back
    band = [(round(v.x, 4), round(v.y, 4)) for v in bv if -0.215 < v.z < -0.195 and -0.32 < v.y < 0.322]
    outline = hull2d(band)
    oc = Vector((sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline), 0))
    near_edge = []
    for v in bv:
        if v.y > 0.3 or v.y < -0.33:
            continue
        d = min(math.hypot(v.x - p[0], v.y - p[1]) for p in outline)
        if d < 0.012:
            near_edge.append(v.z)
    z_wall = sorted(near_edge)[int(len(near_edge) * 0.98)]                   ## the top of the body's outer wall
    z_rim = max(v.z for v in bv if math.hypot(v.x - cen.x, v.y - cen.y) < 0.3 and v.y < 0.3)   ## the bezel the lid rests on
    print("compass body: outline %d points, wall top %.4f, bezel top %.4f" % (len(outline), z_wall, z_rim))
    SEAM = 0.0015
    z_under = z_rim + 0.001
    z_top = z_rim + 0.03
    def ring_at(scale, z, inset=0.0):
        out = []
        for p in outline:
            d = Vector((p[0] - oc.x, p[1] - oc.y, 0))
            ln = d.length
            out.append(Vector((oc.x + d.x * scale - (d.x / ln) * inset, oc.y + d.y * scale - (d.y / ln) * inset, z)))
        return out
    top = ring_at(0.93, z_top)
    shoulder = ring_at(1.0, z_top - 0.008)
    skirt_lo = ring_at(1.0, z_wall + SEAM)
    skirt_in = ring_at(1.0, z_wall + SEAM, inset=0.026)
    under = ring_at(1.0, z_under, inset=0.026)
    nb = len(outline)
    ox = [p[0] for p in outline]
    oy = [p[1] for p in outline]
    def old_face(tris):
        xs = [c[0].x for t in tris for c in t]
        zs = [c[0].z for t in tris for c in t]
        x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
        def f(q):                                                    ## shut, the front is where the open lid's top was
            u = (q.x - min(ox)) / (max(ox) - min(ox))
            w = (q.y - min(oy)) / (max(oy) - min(oy))
            return uv_lookup(tris, x0 + 0.04 + u * (x1 - x0 - 0.08), z1 - 0.04 - w * (z1 - z0 - 0.08))
        return f
    lid.data.materials.append(pixel_material("CompassLidBrass", brass_image(body), 0.45))
    BR = len(lid.data.materials) - 1
    span = max(max(ox) - min(ox), max(oy) - min(oy))
    def planar(q):                                                   ## the cap's brass laid flat across it, edge to edge
        return Vector(((q.x - min(ox)) / span, (q.y - min(oy)) / span))
    def planar_side(q):                                              ## round the skirt: along the outline, and down it
        ang = math.atan2(q.y - oc.y, q.x - oc.x)
        return Vector((ang / math.pi, (q.z - z_wall) / span * 3))
    tex_out_f = tex_in_f = planar
    b = Builder(lid)
    up = Vector((0, 0, 1))
    b.face(top, uv_brass, outward=up, uvf=planar, mat=BR)
    b.face(under[::-1], uv_inside, outward=-up, uvf=planar, mat=BR)
    for k in range(nb):
        k2 = (k + 1) % nb
        mid = (shoulder[k] + shoulder[k2]) / 2
        out = Vector((mid.x - oc.x, mid.y - oc.y, 0)).normalized()
        b.face([top[k], top[k2], shoulder[k2], shoulder[k]], uv_brass, outward=out + up, uvf=planar, mat=BR)
        hinge_side = min(outline[k][1], outline[k2][1]) > 0.2                 ## no skirt where the hinge is: it would foul the knuckles
        if hinge_side:
            b.face([shoulder[k], shoulder[k2], under[k2], under[k]], uv_brass, outward=out, uvf=planar_side, mat=BR)
            continue
        b.face([shoulder[k], shoulder[k2], skirt_lo[k2], skirt_lo[k]], uv_brass, outward=out, uvf=planar_side, mat=BR)
        b.face([skirt_lo[k], skirt_lo[k2], skirt_in[k2], skirt_in[k]], uv_brass, outward=-up, uvf=planar, mat=BR)
        b.face([skirt_in[k], skirt_in[k2], under[k2], under[k]], uv_inside, outward=-out, uvf=planar_side, mat=BR)
    # the new cap was made shut: swing it open about the pin as Meshy's lid stood (the game's hinge swings it back shut)
    CLOSE = 1.6057
    b.turn(Matrix.Translation(pivot) @ Matrix.Rotation(-CLOSE, 4, "X") @ Matrix.Translation(-pivot))
    b.done()
    data["Lid"] = {"type": "hinge", "pivot": pg, "axis": [1.0, 0.0, 0.0], "closed": CLOSE, "offset": [0.0, 0.0, 0.0]}
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEMS, "compass_parts.glb"), export_format="GLB", use_selection=True)
    with open(os.path.join(ITEMS, "compass_parts.json"), "w") as f:
        json.dump(data, f, indent=1)
    print("compass written")


# ---- the camera -----------------------------------------------------------------------------------------------------------------

def camera():
    load(os.path.join(SRC, "camera_meshy.glb"))
    cam = [o for o in bpy.data.objects if o.type == "MESH"][0]
    me = cam.data
    m = cam.matrix_world
    vs = [m @ v.co for v in me.vertices]
    glass = [v for v in vs if v.y < -0.33 and abs(v.x) < 0.08 and -0.2 < v.z < -0.04]
    ax = Vector(((max(v.x for v in glass) + min(v.x for v in glass)) / 2, 0, (max(v.z for v in glass) + min(v.z for v in glass)) / 2))
    print("camera lens axis at x %.4f z %.4f" % (ax.x, ax.z))
    def r_of(p):
        return math.hypot(p.x - ax.x, p.z - ax.z)
    # sample the atlas: the old rim's dark metal and the old glass, before they go
    ring_faces = [f for f in me.polygons if 0.1 < r_of(m @ f.center) < 0.14 and (m.to_3x3() @ f.normal).y < -0.7 and (m @ f.center).y < -0.25]
    glass_faces = [f for f in me.polygons if r_of(m @ f.center) < 0.06 and (m @ f.center).y < -0.33]
    uv_metal = avg_uv(cam, ring_faces)
    uv_glass = avg_uv(cam, glass_faces)
    BOARD = -0.238                                                          ## the lens board's face: the assembly mounts here
    removed = delete_faces(cam, lambda pts, c: r_of(c) < 0.152 and c.y < BOARD + 0.002)
    print("camera: old lens pieces removed (%d faces)" % removed)
    R_FLANGE, R_BARREL, R_GLASS = 0.150, 0.135, 0.135 * 0.60               ## the artwork's hole is 64% of the ring: the glass a touch
                                                                            ## smaller, so the engraving's pixel edge lies on the dark metal
    Y_FLANGE, Y_RING, Y_GLASS = BOARD - 0.012, BOARD - 0.058, BOARD - 0.046
    N = 32
    def circ(r, y):
        return [Vector((ax.x + math.cos(2 * math.pi * k / N) * r, y, ax.z + math.sin(2 * math.pi * k / N) * r)) for k in range(N)]
    cam.data.materials.append(pixel_material("LensMetal", flat_image("lens_metal", 32, (0.11, 0.10, 0.095), 0.18), 0.5))
    METAL = len(cam.data.materials) - 1
    glass_mat = pixel_material("LensGlass", flat_image("lens_glass", 32, (0.035, 0.045, 0.06), 0.1, (0.32, 0.68, 0.22)), 0.08)
    cam.data.materials.append(glass_mat)
    GLASS = len(cam.data.materials) - 1
    def lens_uv(q):                                                     ## the texture laid square across the lens, front on
        return Vector((0.5 + (q.x - ax.x) / (2 * R_FLANGE), 0.5 + (q.z - ax.z) / (2 * R_FLANGE)))
    def barrel_uv(q):                                                   ## round the barrel and down its length
        return Vector((math.atan2(q.z - ax.z, q.x - ax.x) / math.pi, q.y * 4))
    b = Builder(cam)
    fwd = Vector((0, -1, 0))
    axes = (Vector((1, 0, 0)), Vector((0, 0, 1)))
    f_back, f_front = circ(R_FLANGE, BOARD + 0.001), circ(R_FLANGE, Y_FLANGE)
    bar_back, bar_front = circ(R_BARREL, Y_FLANGE), circ(R_BARREL, Y_RING)
    in_front, in_back = circ(R_GLASS, Y_RING), circ(R_GLASS, Y_GLASS)
    for k in range(N):
        k2 = (k + 1) % N
        out = Vector((math.cos(2 * math.pi * (k + 0.5) / N), 0, math.sin(2 * math.pi * (k + 0.5) / N)))
        b.face([f_back[k], f_back[k2], f_front[k2], f_front[k]], uv_metal, outward=out, mat=METAL, uvf=barrel_uv)       ## the flange's edge
        b.face([f_front[k], f_front[k2], bar_back[k2], bar_back[k]], uv_metal, outward=fwd, mat=METAL, uvf=lens_uv)    ## its face
        b.face([bar_back[k], bar_back[k2], bar_front[k2], bar_front[k]], uv_metal, outward=out, mat=METAL, uvf=barrel_uv)   ## the barrel
        b.face([bar_front[k], bar_front[k2], in_front[k2], in_front[k]], uv_metal, outward=fwd, mat=METAL, uvf=lens_uv)   ## engraved ring
        b.face([in_front[k], in_front[k2], in_back[k2], in_back[k]], uv_metal, outward=-out, mat=METAL, uvf=barrel_uv)    ## inside it
    b.face(circ(R_GLASS, Y_GLASS), uv_glass, outward=fwd, mat=GLASS, uvf=lens_uv)                                      ## the glass, set back
    b.done()
    allv = [m @ v.co for v in cam.data.vertices]
    lo = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
    hi = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
    c0 = (lo + hi) / 2
    half = (hi - lo) / 2
    # items.gd aims a "front" clue at (x, y) as fractions of the half-size: Godot x = Blender x, Godot y = Blender z
    print("camera lens \"at\": Vector2(%.4f, %.4f)" % ((ax.x - c0.x) / half.x, (ax.z - c0.z) / half.z))
    longest = max(hi - lo)
    print("camera engraved ring: %.4f across in the game; the artwork's \"w\" (its ring fills 98.4%%): %.4f" % (2 * R_BARREL * 0.28 / longest, 2 * R_BARREL * 0.28 / longest / 0.984))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEMS, "camera.glb"), export_format="GLB", use_selection=True)
    print("camera written")


# ---- the porch monitor ----------------------------------------------------------------------------------------------------------

def monitor():
    """The desk monitor (assets/shop/monitor.glb, from tools/source_models/monitor_meshy.glb): the game draws the porch camera's
    picture on a screen of its own in front of Meshy's glass, cut to a picture tube's round-cornered outline. The bezel's opening is
    squarer at one corner, so a sliver of Meshy's light grey glass showed there. The glass's patch of the texture is painted the dark
    of a tube's edge, so whatever shows past the picture reads as the tube."""
    import numpy as np
    load(os.path.join(SRC, "monitor_meshy.glb"))
    o = [x for x in bpy.data.objects if x.type == "MESH"][0]
    m = o.matrix_world
    me = o.data
    img = None
    for mt in me.materials:
        for nd in mt.node_tree.nodes:
            if nd.type == "TEX_IMAGE":
                img = nd.image
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    uvl = me.uv_layers.active.data
    dark = np.array([0.025, 0.032, 0.028], dtype=np.float32)
    n = 0
    for f in me.polygons:
        nw = m.to_3x3() @ f.normal
        c = m @ f.center
        if nw.y < -0.5 and abs(c.x) < 0.31 and -0.285 < c.z < 0.315 and c.y > -0.278:  ## the glass, recessed well behind the bezel's lip
            uv = [uvl[i].uv.copy() for i in f.loop_indices]
            for k in range(1, len(uv) - 1):
                tri = [uv[0], uv[k], uv[k + 1]]
                xs = [t.x * w for t in tri]
                ys = [t.y * h for t in tri]
                x0, x1 = max(0, int(min(xs)) - 1), min(w - 1, int(max(xs)) + 1)
                y0, y1 = max(0, int(min(ys)) - 1), min(h - 1, int(max(ys)) + 1)
                gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
                (ax_, ay), (bx, by), (cx, cy) = [(xs[i], ys[i]) for i in range(3)]
                den = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
                if abs(den) < 1e-9:
                    continue
                l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
                l2 = ((cy - ay) * (gx - cx) + (ax_ - cx) * (gy - cy)) / den
                inside = (l1 >= 0) & (l2 >= 0) & (1 - l1 - l2 >= 0)
                region = px[y0:y1 + 1, x0:x1 + 1, :3]
                region[inside] = dark
            n += 1
    img.pixels.foreach_set(px.ravel())
    img.pack()
    print("monitor: glass faces painted dark: %d" % n)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "shop", "monitor.glb"), export_format="GLB", use_selection=True)
    print("monitor written")


# ---- the music box ----------------------------------------------------------------------------------------------------------------

def thin_unheld(o, bmf, f):
    """A shard: a needle-thin triangle whose long edge isn't shared with a real face (a proper face beside it, or the other half
    of a thin strip lying in the same plane): Meshy's stray triangles stretched across empty space."""
    m = o.matrix_world
    def thin(g):
        vs = [m @ v.co for v in g.verts]
        es = [(vs[i] - vs[(i + 1) % len(vs)]).length for i in range(len(vs))]
        L = max(es)
        area = g.calc_area() * (m.to_scale().x ** 2)
        return L > 0.03 and (2 * area / L if L > 0 else 0) < L / 14
    if len(f.verts) != 3 or not thin(f):
        return False
    le = max(f.edges, key=lambda e: e.calc_length())
    for g in le.link_faces:
        if g is f:
            continue
        if (not thin(g) and g.calc_area() > 0.0004) or g.normal.dot(f.normal) > 0.98:
            return False
    return True


def drum_image(obj, size_u=64, size_v=32):
    """The drum's brass with its pins: the old drum's own colour, blotchy, with rows of dark pin dots and a pale glint on each."""
    import random
    img = None
    for mt in obj.data.materials:
        if mt and mt.use_nodes:
            for nd in mt.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image:
                    img = nd.image
    w, h = img.size
    pix = list(img.pixels)
    uvl = obj.data.uv_layers.active.data
    cols = []
    for f in obj.data.polygons:
        for i in f.loop_indices:
            u, v = uvl[i].uv
            x, y = min(w - 1, max(0, int(u * w))), min(h - 1, max(0, int(v * h)))
            k = (y * w + x) * 4
            cols.append(pix[k:k + 3])
    cols.sort(key=lambda c: sum(c))
    mid = cols[len(cols) * 3 // 5]
    rnd = random.Random(5)
    out = []
    pins = set()
    for row in range(2, size_v - 1, 3):                                       ## a pin every few pixels, staggered like a tune
        for col in range(rnd.randrange(3), size_u, rnd.choice((3, 4, 5, 6))):
            pins.add((col, row))
    for j in range(size_v):
        for i in range(size_u):
            k = 1.0 + rnd.uniform(-0.06, 0.06)
            c = [min(1.0, ch * k) for ch in mid]
            if (i, j) in pins:
                c = [ch * 0.45 for ch in mid]
            elif (i - 1, j) in pins:
                c = [min(1.0, ch * 1.35) for ch in mid]
            out.extend(c + [1.0])
    im = bpy.data.images.new("music_box_drum", size_u, size_v, alpha=False)
    im.pixels = out
    im.pack()
    return im


def music_box():
    """The music box (assets/items/music_box_parts.glb, from tools/source_models/music_box_parts_split.glb). Meshy's drum, the part
    that turns while it plays, was three overlapping copies of a cylinder with a thin fin along its top and two needles out of one
    end: spinning, the fin and needles swept round and the copies flickered. It's one clean cylinder now on the same axis, with its
    own pinned brass. And the shards (needle-thin triangles stretched across the empty space round the mechanism) go."""
    load(os.path.join(SRC, "music_box_parts_split.glb"))
    body = bpy.data.objects["Body"]
    drum = bpy.data.objects["Drum"]
    bpy.data.objects["Lid"].hide_set(True)                                   ## (so looking down for loose pieces sees past it)
    with open(os.path.join(SRC, "music_box_parts_split.json")) as f:
        data = json.load(f)
    pg = data["Drum"]["pivot"]
    axis_c = Vector((pg[0], -pg[2], pg[1]))                                  ## Godot -> Blender: the drum's spin axis runs along X here
    dv = [world(drum, v.co) for v in drum.data.vertices]
    x0, x1 = min(v.x for v in dv), max(v.x for v in dv)
    zs = sorted(abs(v.z - axis_c.z) for v in dv)
    R = zs[int(len(zs) * 0.9)]                                               ## the cylinder's radius (the fin and needles stick out further)
    drum.data.materials.append(pixel_material("MusicBoxDrum", drum_image(drum), 0.5))
    DM = len(drum.data.materials) - 1
    print("music box drum: x %.3f..%.3f, radius %.4f, old faces removed %d" % (x0, x1, R, delete_faces(drum, lambda pts, c: True)))
    N = 20
    ring = lambda x: [Vector((x, axis_c.y + math.cos(2 * math.pi * k / N) * R, axis_c.z + math.sin(2 * math.pi * k / N) * R)) for k in range(N)]
    a, b = ring(x0), ring(x1)
    bd = Builder(drum)
    L = x1 - x0
    for k in range(N):
        k2 = (k + 1) % N
        out = Vector((0, math.cos(2 * math.pi * (k + 0.5) / N), math.sin(2 * math.pi * (k + 0.5) / N)))
        u0, u1 = k / N, (k + 1) / N
        def uvf(q, u0=u0, u1=u1, k=k):
            ang = (math.atan2(q.z - axis_c.z, q.y - axis_c.y) / (2 * math.pi)) % 1.0
            u = u1 if (abs(ang - u1) < 1e-3 or (u1 == 1.0 and ang < 1e-3)) else (u0 if abs(ang - u0) < 1e-3 else ang)
            return Vector((u, (q.x - x0) / L))
        bd.face([a[k], a[k2], b[k2], b[k]], None, outward=out, mat=DM, uvf=uvf)
    bd.face(a[::-1], None, outward=Vector((-1, 0, 0)), mat=DM, uvf=lambda q: Vector((0.02, 0.5)))
    bd.face(b, None, outward=Vector((1, 0, 0)), mat=DM, uvf=lambda q: Vector((0.02, 0.5)))
    bd.done()
    # the shards round the mechanism (between the drum's frame posts and the comb, below the rim)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    m = body.matrix_world
    gone = []
    for f in bm.faces:
        c = m @ f.calc_center_median()
        vw = [m @ v.co for v in f.verts]
        nx = abs((m.to_3x3() @ f.normal).normalized().x)
        inside = all(x0 + 0.004 < v.x < x1 - 0.004 and math.hypot(v.y - axis_c.y, v.z - axis_c.z) < R * 1.12 for v in vw)   ## (the old drum's collars too)
        across = nx > 0.8 and x0 + 0.01 < c.x < x1 - 0.005 and abs(c.y - axis_c.y) < R and abs(c.z - axis_c.z) < 2.2 * R
        if inside or across:
            gone.append(f)                                                   ## inside the drum, or a plate across it: it turns through them
            continue
        near_end = abs(c.x - x1) < 0.025 and abs(c.y - axis_c.y) < 0.1                ## (a needle down past the drum's right end)
        if (near_end or (-0.225 < c.x < 0.2 and -0.22 < c.y < 0.17 and -0.2 < c.z < -0.03)) and thin_unheld(body, bm, f):
            gone.append(f)
            continue
        vs = [m @ v.co for v in f.verts]                                     ## what's left of the old drum in the box: an upright sheet
        nz = (m.to_3x3() @ f.normal).normalized().z                          ## from the drum's end, along it, right beside its axis
        if abs(nz) < 0.35 and min(v.x for v in vs) < x0 + 0.01 and max(v.x for v in vs) - min(v.x for v in vs) > 0.05 and                 all(abs(v.y - axis_c.y) < 0.12 and abs(v.z - axis_c.z) < 2.0 * R for v in vs):
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()
    print("music box: shards round the mechanism, and the old drum's leftover sheet, removed: %d" % len(gone))
    # three loose pieces found by looking straight down through them: the slanted sheet over the back rim between the hinges, a thin
    # plate stretched across the back of the inside, and a lone stray triangle by the left wall. Each goes only if it's a small piece.
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    probes = [(0.0, 0.194, "the sheet over the back rim"), (0.277, 0.105, "a plate across the back"), (-0.38, 0.131, "a stray triangle")]
    pieces = islands(body)
    loose = set()
    for x, y, what in probes:
        hit, loc, nrm, idx, ob, mx = bpy.context.scene.ray_cast(dg, Vector((x, y, 2.0)), Vector((0, 0, -1)))
        if not hit or ob != body:
            print("music box: nothing to remove at", what)
            continue
        vid = body.data.polygons[idx].vertices[0]
        for isl in pieces:
            if vid in isl and len(isl) <= 30:
                loose |= isl
                print("music box: removing %s (%d vertices)" % (what, len(isl)))
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.verts.ensure_lookup_table()
    gone = [f for f in bm.faces if all(v.index in loose for v in f.verts)]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()
    bpy.data.objects["Lid"].hide_set(False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEMS, "music_box_parts.glb"), export_format="GLB", use_selection=True)
    with open(os.path.join(ITEMS, "music_box_parts.json"), "w") as f:
        json.dump(data, f, indent=1)
    print("music box written")


compass()
camera()
monitor()
music_box()
