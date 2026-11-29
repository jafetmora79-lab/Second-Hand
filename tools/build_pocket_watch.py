"""The pocket watch, built as separate real parts: a turned case with its bezel and hollow, a domed crystal, an enamel dial, three
hands on a central and a small arbor, a knurled winding crown, the suspension bow, a domed hunter cover that matches the bezel and
turns on a hinge at the rim, and the back (the mechanism hinges it open on the bench). The chain is not modelled: the game builds it
from linked pieces and lets it hang (scripts/watch_chain.gd).

The engraved silver is cut from the old model's atlas (assets of the Meshy watch, tools/source_models/pocket_watch_parts_split.glb or
tools/source_models/pocket_watch_atlas.png once saved); the dial is drawn here.

Writes assets/items/pocket_watch_parts.glb and .json.   Run:  blender -b -P tools/build_pocket_watch.py
"""
import bpy, json, math, os, shutil
import numpy as np
from mathutils import Vector, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEMS = os.path.join(ROOT, "assets", "items")
ATLAS_COPY = os.path.join(ROOT, "tools", "source_models", "pocket_watch_atlas.png")
SIZE = 1024
REGIONS = {}
SEG = 32

HINGE_ANGLE = math.radians(212)                      ## where on the rim the cover turns (seen from the front: lower left)
COVER_R = 0.292
OPEN = math.radians(128)
HINGE = Vector((math.cos(HINGE_ANGLE) * 0.297, -0.047, math.sin(HINGE_ANGLE) * 0.297))
HINGE_AXIS = Vector((-math.sin(HINGE_ANGLE), 0, math.cos(HINGE_ANGLE))).normalized()
SUB = Vector((0.0, 0.0, -0.108))                     ## the seconds dial's centre


def old_atlas():
    if not os.path.exists(ATLAS_COPY):               ## the first run keeps the Meshy atlas: the game's copy gets overwritten
        shutil.copyfile(os.path.join(ITEMS, "pocket_watch_parts_Image_0.png"), ATLAS_COPY)
    img = bpy.data.images.load(ATLAS_COPY)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[::-1].copy()


def resize(a, w, h):
    ys = (np.arange(h) + 0.5) * a.shape[0] / h
    xs = (np.arange(w) + 0.5) * a.shape[1] / w
    return a[ys.astype(int)][:, xs.astype(int)]


def line(a, x0, y0, x1, y1, w, col):
    h, W = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:W]
    dx, dy = x1 - x0, y1 - y0
    t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
    a[np.hypot(xx - x0 - t * dx, yy - y0 - t * dy) <= w * 0.5] = col


def dial(base):
    """Aged enamel with roman numerals, a minute track and the small seconds dial, drawn in square pixels."""
    n = 200                                          ## drawn at 200, shown at 400: the same chunky pixels as the rest
    a = resize(base, n, n)
    a[..., :3] = np.clip(a[..., :3] * 0.35 + np.array([0.82, 0.76, 0.62]) * 0.65, 0, 1)
    ink = np.array([0.13, 0.09, 0.07, 1.0])
    c = n / 2.0
    for i in range(60):
        t = math.tau * i / 60
        r0 = 0.9 if i % 5 == 0 else 0.935
        line(a, c + math.sin(t) * c * r0, c - math.cos(t) * c * r0, c + math.sin(t) * c * 0.965, c - math.cos(t) * c * 0.965, 2.2 if i % 5 == 0 else 1.0, ink)
    numerals = ["XII", "I", "II", "III", "IIII", "V", "", "VII", "VIII", "IX", "X", "XI"]
    for hour, text in enumerate(numerals):
        if not text:
            continue
        t = math.tau * hour / 12
        cx, cy = c + math.sin(t) * c * 0.72, c - math.cos(t) * c * 0.72
        ux, uy = math.cos(t), math.sin(t)             ## across the numeral
        vx, vy = math.sin(t), -math.cos(t)            ## toward the rim
        widths = {"I": 5.0, "V": 10.0, "X": 10.0}
        total = sum(widths[ch] for ch in text)
        x = -total * 0.5
        for ch in text:
            w = widths[ch]
            def p(u, v, x=x, w=w):
                return (cx + ux * (x + u * w) + vx * v * 9.0, cy + uy * (x + u * w) + vy * v * 9.0)
            strokes = {"I": [((0.5, -1), (0.5, 1), 2.4)], "V": [((0.12, 1), (0.5, -1), 2.4), ((0.88, 1), (0.5, -1), 1.4)],
                       "X": [((0.12, 1), (0.88, -1), 2.4), ((0.88, 1), (0.12, -1), 1.4)]}[ch]
            for s, e, wd in strokes:
                line(a, *p(*s), *p(*e), wd, ink)
            for v in (-1, 1):
                line(a, *p(0.1, v), *p(0.9, v), 1.2, ink)
            x += w
    sx, sy, sr = c + SUB.x / 0.238 * c, c - SUB.z / 0.238 * c, c * 0.25
    for i in range(48):
        t0, t1 = math.tau * i / 48, math.tau * (i + 1) / 48
        line(a, sx + math.sin(t0) * sr, sy - math.cos(t0) * sr, sx + math.sin(t1) * sr, sy - math.cos(t1) * sr, 1.2, ink)
    for i in range(12):
        t = math.tau * i / 12
        line(a, sx + math.sin(t) * sr * 0.76, sy - math.cos(t) * sr * 0.76, sx + math.sin(t) * sr * 0.94, sy - math.cos(t) * sr * 0.94, 1.0, ink)
    return a


def make_atlas(src):
    k = src.shape[0] / 1024.0
    def cut(x0, y0, x1, y1):
        return src[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)].copy()
    atlas = np.zeros((SIZE, SIZE, 4), dtype=np.float32)
    atlas[..., 3] = 1.0

    def put(name, tile, x, y, w, h):
        t = resize(tile, w, h)
        atlas[y - 4:y + h + 4, x - 4:x + w + 4] = np.pad(t, ((4, 4), (4, 4), (0, 0)), mode="edge")
        REGIONS[name] = (x, y, w, h)

    def silver(t, gain):
        t = t.copy()
        grey = t[..., :3].mean(axis=2, keepdims=True)
        t[..., :3] = np.clip((t[..., :3] * 0.45 + grey * 0.55) * gain, 0, 1)
        return t

    filigree = silver(cut(330, 665, 530, 855), 1.35)
    put("engraved", filigree, 8, 8, 400, 400)
    put("dial", dial(cut(500, 450, 620, 570)), 424, 8, 400, 400)
    put("band", silver(cut(215, 165, 385, 188), 1.3), 8, 424, 512, 64)
    put("silver", silver(cut(360, 690, 500, 830), 1.4), 8, 504, 256, 192)
    put("silver_dark", silver(cut(360, 690, 500, 830), 0.8), 280, 504, 256, 192)
    put("silver_inner", silver(cut(330, 665, 530, 855), 0.4), 424 + 408, 424, 176, 176)
    reed = np.ones((64, 256, 4), dtype=np.float32)
    for x in range(256):
        reed[:, x, :3] = np.array([0.78, 0.72, 0.62]) * (1.0 if (x // 8) % 2 == 0 else 0.5)
    put("reed", reed, 8, 712, 256, 64)

    def flat(name, rgb, x, y):
        t = np.ones((64, 64, 4), dtype=np.float32)
        t[..., :3] = np.array(rgb) / 255.0
        put(name, t, x, y, 64, 64)

    flat("steel_blue", (28, 30, 48), 280, 712)
    flat("works", (96, 74, 38), 360, 712)
    flat("glass", (215, 228, 232), 440, 712)
    return atlas


class Mesh:
    def __init__(self):
        self.v, self.f, self.uv, self.m = [], [], [], []

    def poly(self, pts, region, uvs, out, mat=0):
        x, y, w, h = REGIONS[region]
        pts = [Vector(p) for p in pts]
        uvs = list(uvs)
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(Vector(out)) < 0:
            pts.reverse()
            uvs.reverse()
        base = len(self.v)
        self.v.extend(pts)
        self.f.append(list(range(base, base + len(pts))))
        self.uv.append([((x + u * w) / SIZE, 1.0 - (y + (1.0 - v) * h) / SIZE) for u, v in uvs])
        self.m.append(mat)

    def lathe(self, profile, region, inward=False, mat=0, n=SEG, planar=0.0, flip_u=False):
        """Turns a profile of (radius, y) about the y axis (front to back). The faces look away from the axis and along the way the
        profile runs (anticlockwise in (r, -y)); `inward` flips them. `planar` > 0 lays the texture flat across that radius."""
        for k in range(len(profile) - 1):
            (r0, y0), (r1, y1) = profile[k], profile[k + 1]
            nr, ny = -(y1 - y0), (r1 - r0)                ## the profile's normal in (r, y)
            if inward:
                nr, ny = -nr, -ny
            for i in range(n):
                a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
                am = (a0 + a1) * 0.5
                p = lambda r, y, a: Vector((math.cos(a) * r, y, math.sin(a) * r))
                pts = [p(r0, y0, a0), p(r0, y0, a1), p(r1, y1, a1), p(r1, y1, a0)]
                if r0 < 1e-6:
                    pts = [p(0, y0, a0), p(r1, y1, a1), p(r1, y1, a0)]
                elif r1 < 1e-6:
                    pts = [p(r0, y0, a0), p(r0, y0, a1), p(0, y1, a0)]
                if planar > 0:
                    s = -1.0 if flip_u else 1.0
                    uvs = [(0.5 + s * q.x / planar * 0.5, 0.5 + q.z / planar * 0.5) for q in pts]
                else:
                    u0 = (i * 3 % n) / n
                    u1 = u0 + 3.0 / n
                    v0, v1 = k / (len(profile) - 1), (k + 1) / (len(profile) - 1)
                    uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)][:len(pts)]
                    if len(pts) == 3:
                        uvs = [(u0, v0), (u1, v1), (u0, v1)]
                out = Vector((math.cos(am) * nr, ny, math.sin(am) * nr))
                self.poly(pts, region, uvs, out, mat)

    def cyl(self, a, b, r, region, n=10, r2=None):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        s = axis.orthogonal().normalized()
        t = axis.cross(s)
        r2 = r if r2 is None else r2
        ra = [a + (s * math.cos(math.tau * i / n) + t * math.sin(math.tau * i / n)) * r for i in range(n)]
        rb = [b + (s * math.cos(math.tau * i / n) + t * math.sin(math.tau * i / n)) * r2 for i in range(n)]
        for i in range(n):
            j = (i + 1) % n
            self.poly([ra[i], ra[j], rb[j], rb[i]], region, [(i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, 1), (i / n, 1)], (ra[i] + ra[j]) * 0.5 - a)
        for ring, d in ((ra, -axis), (rb, axis)):
            self.poly(ring, region, [(0.5 + 0.5 * math.cos(math.tau * i / n), 0.5 + 0.5 * math.sin(math.tau * i / n)) for i in range(n)], d)

    def torus(self, centre, axis, R, r, region, n=20, m=6):
        c, axis = Vector(centre), Vector(axis).normalized()
        s = axis.orthogonal().normalized()
        t = axis.cross(s)
        def p(i, j):
            a, b = math.tau * i / n, math.tau * j / m
            d = s * math.cos(a) + t * math.sin(a)
            return c + d * (R + r * math.cos(b)) + axis * r * math.sin(b)
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            ring_c = c + (s * math.cos(a) + t * math.sin(a)) * R
            for j in range(m):
                pts = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
                mid = sum(pts, Vector()) / 4
                self.poly(pts, region, [(0, j / m), (1, j / m), (1, (j + 1) / m), (0, (j + 1) / m)], mid - ring_c)

    def flat_shape(self, pts, y, region):
        """A flat plate facing the front, outline given as (x, z)."""
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))        ## (concave: wind by its area)
        if area < 0:
            pts = pts[::-1]
        x, y0, w, h = REGIONS[region]
        base = len(self.v)
        self.v.extend(Vector((px, y, pz)) for px, pz in pts)
        self.f.append(list(range(base, base + len(pts))))
        self.uv.append([((x + w * 0.5) / SIZE, 1.0 - (y0 + h * 0.5) / SIZE) for _ in pts])
        self.m.append(0)

    def object(self, name, mats, origin=Vector((0, 0, 0))):
        me = bpy.data.meshes.new(name)
        me.from_pydata([v - origin for v in self.v], [], self.f)
        lay = me.uv_layers.new(name="UVMap")
        for poly, uvs, mi in zip(me.polygons, self.uv, self.m):
            poly.material_index = mi
            for li, uv in zip(poly.loop_indices, uvs):
                lay.data[li].uv = uv
        for mat in mats:
            me.materials.append(mat)
        me.update()
        o = bpy.data.objects.new(name, me)
        o.location = origin
        bpy.context.scene.collection.objects.link(o)
        return o


def body():
    m = Mesh()
    # the case band: from the back's seat round to the bezel and its inner lip down to the dial
    m.lathe([(0.262, 0.05), (0.288, 0.044), (0.302, 0.022), (0.296, 0.012), (0.302, 0.002), (0.298, -0.024), (0.286, -0.04),
             (0.268, -0.047), (0.25, -0.047), (0.24, -0.04), (0.238, -0.012)], "band")
    m.lathe([(0.238, -0.006), (0.25, 0.05), (0.262, 0.05)], "silver_dark", inward=False)
    m.lathe([(0.238, -0.012), (0.12, -0.012), (0.0, -0.012)], "dial", planar=0.238)
    m.lathe([(0.0, -0.006), (0.12, -0.006), (0.238, -0.006)], "works")
    # the pendant: a collar and a stem up to the crown, and the two ears the bow turns in
    m.cyl((0, 0.004, 0.29), (0, 0.004, 0.318), 0.036, "silver")
    m.cyl((0, 0.004, 0.315), (0, 0.004, 0.35), 0.017, "silver_dark")
    for sx in (-1, 1):
        m.cyl((sx * 0.022, 0.004, 0.345), (sx * 0.058, 0.004, 0.362), 0.013, "silver", 8)
    # the bow: a ring through the ears, seen face on
    m.torus((0, 0.004, 0.425), (0, 1, 0), 0.078, 0.0125, "silver")
    # the cover's hinge: the case's two knuckles
    for a, b in ((-0.062, -0.024), (0.024, 0.062)):
        m.cyl(HINGE + HINGE_AXIS * a, HINGE + HINGE_AXIS * b, 0.0115, "silver_dark", 8)
    # the centre arbor and the seconds' arbor
    m.cyl((0, -0.012, 0), (0, -0.034, 0), 0.0055, "steel_blue", 8)
    m.cyl((SUB.x, -0.012, SUB.z), (SUB.x, -0.022, SUB.z), 0.0035, "steel_blue", 6)
    return m


def crystal():
    m = Mesh()
    m.lathe([(0.249, -0.045), (0.225, -0.05), (0.18, -0.055), (0.1, -0.06), (0.0, -0.062)], "glass", mat=1)
    return m


def case_back():
    m = Mesh()
    m.lathe([(0.0, 0.078), (0.09, 0.077), (0.18, 0.072), (0.248, 0.061), (0.264, 0.05)], "engraved", planar=0.28, flip_u=True)
    m.lathe([(0.25, 0.05), (0.18, 0.064), (0.09, 0.069), (0.0, 0.07)], "silver_dark")
    return m


def cover():
    """The hunter lid, modelled shut: domed over the crystal, its rim on the bezel."""
    m = Mesh()
    m.lathe([(COVER_R, -0.05), (0.26, -0.062), (0.2, -0.074), (0.11, -0.083), (0.0, -0.086)], "engraved", planar=COVER_R)
    m.lathe([(0.262, -0.0472), (0.288, -0.0472), (COVER_R, -0.05)], "band")
    m.lathe([(0.0, -0.076), (0.1, -0.074), (0.18, -0.068), (0.235, -0.058), (0.262, -0.0472)], "silver_inner", planar=0.262, mat=1)       ## polished once, dulled since
    # its own knuckle, between the case's two
    m.cyl(HINGE + HINGE_AXIS * -0.022, HINGE + HINGE_AXIS * 0.022, 0.0118, "silver", 8)
    inward = (Vector((0, HINGE.y, 0)) - HINGE).normalized()
    m.cyl(HINGE, HINGE + inward * 0.03, 0.007, "silver", 6)
    return m


def crown():
    m = Mesh()
    m.cyl((0, 0.004, 0.348), (0, 0.004, 0.36), 0.03, "silver", 16, r2=0.044)
    m.cyl((0, 0.004, 0.36), (0, 0.004, 0.384), 0.044, "reed", 16)
    m.cyl((0, 0.004, 0.384), (0, 0.004, 0.394), 0.044, "silver", 16, r2=0.024)
    return m


def hand(kind):
    m = Mesh()
    y = {"hour": -0.019, "minute": -0.024, "second": -0.018}[kind]
    c = SUB if kind == "second" else Vector((0, 0, 0))
    length, width, angle = {"hour": (0.118, 0.011, math.radians(-55)), "minute": (0.19, 0.0075, math.radians(48)),
                            "second": (0.048, 0.0026, math.radians(150))}[kind]
    d = Vector((math.sin(angle), math.cos(angle)))
    s = Vector((d.y, -d.x))
    pts = [-d * length * 0.22 + s * width * 0.45, d * length * 0.62 + s * width, d * length * 0.72 + s * width * 1.6 if kind != "second" else d * length * 0.72 + s * width,
           d * length, d * length * 0.72 - (s * width * 1.6 if kind != "second" else s * width), d * length * 0.62 - s * width, -d * length * 0.22 - s * width * 0.45]
    m.flat_shape([(c.x + p.x, c.z + p.y) for p in pts], y, "steel_blue")
    m.cyl((c.x, y + 0.001, c.z), (c.x, y - 0.0025, c.z), width * 1.3, "steel_blue", 10)
    return m


def godot(v):
    return [round(v.x, 5), round(v.z, 5), round(-v.y, 5)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    atlas = make_atlas(old_atlas())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    img = bpy.data.images.new("Image_0", SIZE, SIZE, alpha=True)
    img.pixels = atlas[::-1].ravel().tolist()
    img.file_format = "PNG"
    img.pack()

    def material(name, rough, metal, alpha=1.0):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.use_backface_culling = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if alpha < 1.0:
            bsdf.inputs["Base Color"].default_value = (0.8, 0.87, 0.9, 1.0)
            bsdf.inputs["Alpha"].default_value = alpha
            mat.surface_render_method = "BLENDED"
        else:
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = img
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        return mat

    silver = material("Watch", 0.66, 0.2)
    glass = material("Crystal", 0.06, 0.0, 0.1)
    body().object("Body", [silver])
    crystal().object("Crystal", [silver, glass])
    case_back().object("CaseBack", [silver])
    co = cover().object("Cover", [silver, material("HollowCover", 0.95, 0.0)], HINGE)       ## ("Hollow...": the game gives it no shine)
    co.rotation_mode = "AXIS_ANGLE"
    co.rotation_axis_angle = (OPEN, *HINGE_AXIS)
    crown().object("Crown", [silver], Vector((0, 0.004, 0.37)))
    for name, kind, at in (("HandHour", "hour", Vector((0, -0.019, 0))), ("HandMinute", "minute", Vector((0, -0.024, 0))),
                           ("HandSecond", "second", Vector((SUB.x, -0.018, SUB.z)))):
        hand(kind).object(name, [silver], at)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEMS, "pocket_watch_parts.glb"), export_format="GLB", use_selection=True)
    front = [0.0, 0.0, 1.0]
    data = {
        "Cover": {"type": "hinge", "pivot": godot(HINGE), "axis": godot(HINGE_AXIS), "closed": round(-OPEN, 5), "offset": [0, 0, 0], "click": True},
        "Crown": {"type": "spin", "role": "crown", "pivot": [0, 0.37, -0.004], "axis": [0.0, 1.0, 0.0]},
        "HandHour": {"type": "spin", "role": "hand_hour", "pivot": [0, 0, 0.019], "axis": front},
        "HandMinute": {"type": "spin", "role": "hand_minute", "pivot": [0, 0, 0.024], "axis": front},
        "HandSecond": {"type": "spin", "role": "hand_second", "pivot": godot(Vector((SUB.x, -0.018, SUB.z))), "axis": front},
        "Chain": {"type": "links", "anchor": godot(Vector((0, 0.004, 0.503))), "length": 1.12, "links": 28},
    }
    with open(os.path.join(ITEMS, "pocket_watch_parts.json"), "w") as f:
        json.dump(data, f, indent=1)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("pocket watch built: %d triangles" % tris)


main()
