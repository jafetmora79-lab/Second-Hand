"""The music box, built as a real object: a hollow body with walls of one thickness, a fitted lid on two brass hinges, a mortise lock
(keyhole in the front, a keeper under the lid that drops into the lock's slot), and the works: a bedplate on posts, a pinned brass
cylinder with its gear, a steel comb, a meshing pinion with a fly, and a winding key whose shaft runs through the side wall.

Its textures are cut from the old model's own atlas (tools/source_models/music_box_parts_split.glb), so it keeps its wood and inlay.

Writes assets/items/music_box_parts.glb (Body, Lid, Key, Drum, Pinion, Fly) and music_box_parts.json.
Run:  blender -b -P tools/build_music_box.py
"""
import bpy, json, math, os, random
import numpy as np
from mathutils import Vector, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEMS = os.path.join(ROOT, "assets", "items")
SRC = os.path.join(ROOT, "tools", "source_models", "music_box_parts_split.glb")

# ---- sizes (Blender: x across, y front(-) to back(+), z up) -----------------------------------------------------------------------
W, D, H = 0.36, 0.22, 0.26          ## half width, half depth, height of the body
T = 0.034                           ## every wall, the floor and the lid's panel
LID = 0.09                          ## the lid's height
GAP = 0.0012                        ## the seam between lid and body
OPEN = math.radians(105.0)
HINGE = Vector((0.0, D + 0.007, H + GAP * 0.5))
HINGE_X = (-0.22, 0.22)
PLATE_TOP = 0.09
AXIS = Vector((0.0, 0.02, 0.141))   ## the cylinder's axle (along x)
R = 0.047
KEY_Z, KEY_Y = 0.14, 0.02

# ---- the atlas --------------------------------------------------------------------------------------------------------------------
SIZE = 1024
REGIONS = {}                        ## name -> (x, y, w, h) in atlas pixels, y from the top


def old_atlas():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC)
    img = [i for i in bpy.data.images if i.size[0] >= 1024][0]
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[::-1].copy()          ## rows from the top


def resize(a, w, h):
    ys = (np.arange(h) + 0.5) * a.shape[0] / h
    xs = (np.arange(w) + 0.5) * a.shape[1] / w
    return a[ys.astype(int)][:, xs.astype(int)]


def make_atlas(src):
    k = src.shape[0] / 1932.0                          ## (the regions were read off the atlas shown at 1932 px)
    def cut(x0, y0, x1, y1):
        return src[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)].copy()
    atlas = np.zeros((SIZE, SIZE, 4), dtype=np.float32)
    atlas[..., 3] = 1.0

    def put(name, tile, x, y, w, h):
        t = resize(tile, w, h)
        p = 4                                          ## bleed past the edges, so mipmaps don't pull in neighbours
        big = np.pad(t, ((p, p), (p, p), (0, 0)), mode="edge")
        atlas[y - p:y + h + p, x - p:x + w + p] = big
        REGIONS[name] = (x, y, w, h)

    front = cut(868, 300, 1105, 852)
    # the old latch left a dark blot beside the inlay: cover it with the clean wood opposite, mirrored
    fh, fw = front.shape[:2]
    bx0, by0, bx1, by1 = int(fw * 0.66), int(fh * 0.33), fw, int(fh * 0.62)
    patch = front[by0:by1, fw - bx1:fw - bx0][:, ::-1]
    front[by0:by1, bx0:bx1] = patch
    put("front", np.rot90(front, 1), 8, 8, 576, 208)
    put("back", np.rot90(cut(250, 296, 512, 862), 1), 8, 232, 576, 208)
    put("side", np.rot90(cut(38, 866, 285, 1200), 1), 600, 8, 352, 208)
    put("lid_top", cut(610, 1225, 1150, 1690), 600, 232, 400, 244)
    put("lid_in", np.rot90(cut(1530, 1495, 1835, 1860), 1), 8, 464, 400, 244)
    put("inside", cut(1100, 80, 1570, 290), 424, 496, 360, 160)
    put("rim", cut(262, 320, 500, 700), 800, 496, 208, 208)
    bright = cut(75, 168, 440, 212)
    bright[..., :3] = np.clip(bright[..., :3] * 1.45, 0, 1)             ## polished by hands: it reads against the dark wood
    put("brass", bright, 8, 728, 360, 48)
    put("brass_dark", cut(250, 75, 455, 118), 8, 792, 360, 48)
    put("drum", cut(520, 128, 672, 176), 384, 728, 256, 96)
    pale = cut(610, 1225, 1150, 1690)
    pale[..., :3] = np.clip(pale[..., :3] * 1.9 + 0.04, 0, 1)
    put("underside", pale, 600, 856, 300, 160)
    rng = np.random.default_rng(4)

    def flat(name, rgb, noise, x, y, w, h, cell=6):
        n = rng.random((h // cell + 1, w // cell + 1))
        n = np.kron(n, np.ones((cell, cell)))[:h, :w]
        t = np.ones((h, w, 4), dtype=np.float32)
        for c in range(3):
            t[..., c] = np.clip(rgb[c] / 255.0 * (1.0 + (n - 0.5) * noise), 0, 1)
        put(name, t, x, y, w, h)

    flat("steel", (150, 152, 155), 0.28, 656, 728, 160, 96)
    flat("steel_dark", (86, 84, 84), 0.3, 832, 728, 160, 96)
    flat("dark", (14, 9, 6), 0.2, 8, 856, 96, 96)
    flat("felt", (74, 24, 22), 0.22, 120, 856, 160, 96)
    return atlas


# ---- geometry ---------------------------------------------------------------------------------------------------------------------
class Mesh:
    def __init__(self):
        self.v, self.f, self.uv = [], [], []

    def quad(self, pts, region, uvs):
        x, y, w, h = REGIONS[region]
        base = len(self.v)
        self.v.extend(Vector(p) for p in pts)
        self.f.append(list(range(base, base + len(pts))))
        self.uv.append([((x + u * w) / SIZE, 1.0 - (y + (1.0 - v) * h) / SIZE) for u, v in uvs])

    def face(self, pts, region, out, up=None, span=None):
        """A flat face, wound to face `out`, its texture laid flat: u across, v toward `up`. `span` (u0, v0, u1, v1) picks part."""
        pts = [Vector(p) for p in pts]
        out = Vector(out).normalized()
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.dot(out) < 0:
            pts.reverse()
        if up is None:
            up = Vector((0, 0, 1)) if abs(out.z) < 0.9 else Vector((0, 1, 0))
        up = Vector(up)
        right = up.cross(out).normalized()
        us = [p.dot(right) for p in pts]
        vs = [p.dot(up) for p in pts]
        u0, v0, u1, v1 = span or (0.0, 0.0, 1.0, 1.0)
        du, dv = max(max(us) - min(us), 1e-6), max(max(vs) - min(vs), 1e-6)
        self.quad(pts, region, [(u0 + (u1 - u0) * (a - min(us)) / du, v0 + (v1 - v0) * (b - min(vs)) / dv) for a, b in zip(us, vs)])

    def box(self, lo, hi, region, faces="xXyYzZ", regions=None):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        sides = {"x": ([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (-1, 0, 0)),
                 "X": ([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0)),
                 "y": ([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0)),
                 "Y": ([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0)),
                 "z": ([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1)),
                 "Z": ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1))}
        for key in faces:
            pts, out = sides[key]
            self.face(pts, (regions or {}).get(key, region), out)

    def cyl(self, a, b, r, region, n=12, cap=None, r2=None):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        s = axis.orthogonal().normalized()
        t = axis.cross(s)
        r2 = r if r2 is None else r2
        ring = lambda c, rr: [c + (s * math.cos(2 * math.pi * i / n) + t * math.sin(2 * math.pi * i / n)) * rr for i in range(n)]
        ra, rb = ring(a, r), ring(b, r2)
        for i in range(n):
            j = (i + 1) % n
            out = (ra[i] + ra[j]) * 0.5 - a
            pts = [ra[i], ra[j], rb[j], rb[i]]
            uvs = [(i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, 1), (i / n, 1)]
            nn = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            if nn.dot(out) < 0:
                pts.reverse()
                uvs.reverse()
            self.quad(pts, region, uvs)
        self.face(ra, cap or region, -axis, up=s)
        self.face(rb, cap or region, axis, up=s)

    def gear(self, centre, axis, r, thick, teeth, region):
        c, axis = Vector(centre), Vector(axis).normalized()
        s = axis.orthogonal().normalized()
        t = axis.cross(s)
        outline = []
        for i in range(teeth):
            for f, rr in ((0.0, r * 0.82), (0.2, r), (0.5, r), (0.7, r * 0.82)):
                a = 2 * math.pi * (i + f) / teeth
                outline.append((s * math.cos(a) + t * math.sin(a)) * rr)
        lo = [c - axis * thick * 0.5 + p for p in outline]
        hi = [c + axis * thick * 0.5 + p for p in outline]
        n = len(outline)
        for i in range(n):
            j = (i + 1) % n
            self.face([lo[i], lo[j], hi[j], hi[i]], region, (outline[i] + outline[j]) * 0.5, up=axis)
        for ring, side in ((lo, -1), (hi, 1)):
            mid = c + axis * thick * 0.5 * side
            for i in range(n):
                self.face([mid, ring[i], ring[(i + 1) % n]], region, axis * side, up=s)
        self.cyl(c - axis * (thick * 0.9), c + axis * (thick * 0.9), r * 0.2, "steel", 8)

    def object(self, name, mat, origin=Vector((0, 0, 0))):
        me = bpy.data.meshes.new(name)
        me.from_pydata([v - origin for v in self.v], [], self.f)
        lay = me.uv_layers.new(name="UVMap")
        for poly, uvs in zip(me.polygons, self.uv):
            for li, uv in zip(poly.loop_indices, uvs):
                lay.data[li].uv = uv
        me.materials.append(mat)
        me.update()
        o = bpy.data.objects.new(name, me)
        o.location = origin
        bpy.context.scene.collection.objects.link(o)
        return o


def body():
    m = Mesh()
    X, Y = W, D
    xi, yi = W - T, D - T
    # outside: four walls and the underside, each its own panel of wood
    m.face([(-X, -Y, 0), (X, -Y, 0), (X, -Y, H), (-X, -Y, H)], "front", (0, -1, 0))
    m.face([(-X, Y, 0), (X, Y, 0), (X, Y, H), (-X, Y, H)], "back", (0, 1, 0))
    for sx in (-1, 1):
        m.face([(sx * X, -Y, 0), (sx * X, Y, 0), (sx * X, Y, H), (sx * X, -Y, H)], "side", (sx, 0, 0))
    m.face([(-X, -Y, 0), (X, -Y, 0), (X, Y, 0), (-X, Y, 0)], "underside", (0, 0, -1))     ## plain pale wood, never waxed: the mark under it reads
    # the rim: the walls' top edge, mitred at the corners
    out = [(-X, -Y), (X, -Y), (X, Y), (-X, Y)]
    inn = [(-xi, -yi), (xi, -yi), (xi, yi), (-xi, yi)]
    for i in range(4):
        j = (i + 1) % 4
        m.face([(out[i][0], out[i][1], H), (out[j][0], out[j][1], H), (inn[j][0], inn[j][1], H), (inn[i][0], inn[i][1], H)], "rim", (0, 0, 1))
        a, b = inn[i], inn[j]
        mid = Vector((-(a[0] + b[0]), -(a[1] + b[1]), 0))
        m.face([(a[0], a[1], T), (b[0], b[1], T), (b[0], b[1], H), (a[0], a[1], H)], "inside", mid)
    m.face([(-xi, -yi, T), (xi, -yi, T), (xi, yi, T), (-xi, yi, T)], "felt", (0, 0, 1))
    # four small feet
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (X - 0.045), sy * (Y - 0.045)
            m.box((cx - 0.028, cy - 0.028, -0.012), (cx + 0.028, cy + 0.028, 0.0), "brass_dark", "xXyYz")
    # the lock: its case is let into the front wall; outside, the escutcheon and keyhole; on the rim, the plate with the keeper's slot
    e = -Y - 0.006
    m.box((-0.043, e, 0.17), (0.043, -Y, 0.244), "brass", "xXyzZ")
    m.cyl((0, e - 0.0012, 0.216), (0, e, 0.216), 0.0095, "dark", 10)
    m.box((-0.0042, e - 0.0012, 0.19), (0.0042, e, 0.214), "dark", "xXyzZ")
    for sx in (-0.024, 0.024):
        for sz in (0.188, 0.228):
            m.cyl((sx, e - 0.0015, sz), (sx, e, sz), 0.0042, "brass_dark", 8)
    m.box((-0.06, -Y + 0.007, H), (0.06, -Y + 0.028, H + 0.0006), "brass", "xXyYZ")
    m.box((-0.022, -Y + 0.012, H + 0.0006), (0.022, -Y + 0.023, H + 0.001), "dark", "Z")
    # the hinges' body halves: a leaf screwed to the back, and the outer two knuckles
    for hx in HINGE_X:
        m.box((hx - 0.036, Y, H - 0.042), (hx + 0.036, Y + 0.0035, H - 0.002), "brass", "xXYzZ")
        m.box((hx - 0.036, Y - 0.004, H - 0.006), (hx + 0.036, Y + 0.006, H - 0.0006), "brass_dark", "xXYzZ")
        for a, b in ((-0.036, -0.013), (0.013, 0.036)):
            m.cyl((hx + a, HINGE.y, HINGE.z), (hx + b, HINGE.y, HINGE.z), 0.0072, "brass", 10)
        for sx in (-0.024, 0.024):
            m.cyl((hx + sx, Y + 0.0035, H - 0.025), (hx + sx, Y + 0.005, H - 0.025), 0.0045, "steel_dark", 8)
    # the works: a brass bedplate on four posts screwed to the floor
    m.box((-0.285, -0.14, PLATE_TOP - 0.012), (0.285, 0.14, PLATE_TOP), "brass_dark", regions={"Z": "brass"})
    for sx in (-0.262, 0.262):
        for sy in (-0.115, 0.115):
            m.cyl((sx, sy, T), (sx, sy, PLATE_TOP - 0.012), 0.012, "brass_dark", 8)
            m.cyl((sx, sy, PLATE_TOP), (sx, sy, PLATE_TOP + 0.005), 0.01, "steel", 10)
            m.box((sx - 0.008, sy - 0.0016, PLATE_TOP + 0.005), (sx + 0.008, sy + 0.0016, PLATE_TOP + 0.0056), "dark", "Z")
    # the cylinder's two bearings
    for bx in (-0.238, 0.172):
        m.box((bx - 0.008, AXIS.y - 0.022, PLATE_TOP), (bx + 0.008, AXIS.y + 0.022, AXIS.z + 0.014), "brass")
        m.cyl((bx - 0.011, AXIS.y, AXIS.z), (bx + 0.011, AXIS.y, AXIS.z), 0.009, "steel", 8)
    # the comb: a steel bar on its block, screwed down in front of the cylinder, its teeth reaching to the pins
    cz = AXIS.z - 0.004
    m.box((-0.215, -0.112, PLATE_TOP), (0.125, -0.074, cz - 0.004), "brass_dark")
    m.box((-0.22, -0.115, cz - 0.004), (0.13, -0.072, cz + 0.004), "steel")
    teeth = 22
    pitch = 0.344 / teeth
    for i in range(teeth):
        x0 = -0.217 + i * pitch
        tip = AXIS.y - R - 0.0045
        m.box((x0, -0.072, cz - 0.0022), (x0 + pitch * 0.68, tip - 0.012 * (1.0 - i / teeth) * 0.35, cz + 0.0022), "steel", "xXYzZ")
    for sx in (-0.19, -0.045, 0.1):
        m.cyl((sx, -0.094, cz + 0.004), (sx, -0.094, cz + 0.009), 0.01, "steel_dark", 10)
        m.box((sx - 0.008, -0.0955, cz + 0.009), (sx + 0.008, -0.0925, cz + 0.0096), "dark", "Z")
    # the pinion's and the fly's posts, behind the cylinder
    m.box((0.14, 0.078, PLATE_TOP), (0.156, 0.098, 0.128), "brass")
    m.cyl((0.205, 0.098, PLATE_TOP), (0.205, 0.098, PLATE_TOP + 0.012), 0.012, "brass", 8)
    # the winding shaft's bush through the side wall, inside and out
    m.cyl((xi - 0.012, KEY_Y, KEY_Z), (xi, KEY_Y, KEY_Z), 0.02, "brass_dark", 10)
    m.cyl((X, KEY_Y, KEY_Z), (X + 0.006, KEY_Y, KEY_Z), 0.026, "brass", 12)
    return m


def lid():
    """Modelled shut: the same footprint as the body, a panel and four rim walls of the same thickness, chamfered on top."""
    m = Mesh()
    X, Y = W, D
    xi, yi = W - T, D - T
    z0, z1 = H + GAP, H + LID
    c = 0.016
    zc = z1 - c
    zin = z1 - T
    out = [(-X, -Y), (X, -Y), (X, Y), (-X, Y)]
    top = [(-X + c, -Y + c), (X - c, -Y + c), (X - c, Y - c), (-X + c, Y - c)]
    inn = [(-xi, -yi), (xi, -yi), (xi, yi), (-xi, yi)]
    regs = ["front", "side", "back", "side"]
    for i in range(4):
        j = (i + 1) % 4
        a, b = out[i], out[j]
        n = Vector((a[0] + b[0], a[1] + b[1], 0))
        m.face([(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], zc), (a[0], a[1], zc)], "rim", n)
        m.face([(a[0], a[1], zc), (b[0], b[1], zc), (top[j][0], top[j][1], z1), (top[i][0], top[i][1], z1)], "rim", n + Vector((0, 0, 0.3)),
               up=Vector((0, 0, 1)))
        m.face([(a[0], a[1], z0), (b[0], b[1], z0), (inn[j][0], inn[j][1], z0), (inn[i][0], inn[i][1], z0)], "rim", (0, 0, -1))
        p, q = inn[i], inn[j]
        m.face([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], zin), (p[0], p[1], zin)], "inside", Vector((-(p[0] + q[0]), -(p[1] + q[1]), 0)))
    m.face([(p[0], p[1], z1) for p in top], "lid_top", (0, 0, 1))
    m.face([(p[0], p[1], zin) for p in inn], "lid_in", (0, 0, -1), up=Vector((0, -1, 0)))
    # the keeper: a plate on the underside of the front rim and its hooked tongue, which drops into the slot in the lock's plate
    m.box((-0.05, -Y + 0.008, z0 - 0.0008), (0.05, -Y + 0.027, z0), "brass", "xXyYz")
    m.box((-0.016, -Y + 0.0145, z0 - 0.024), (0.016, -Y + 0.0205, z0 - 0.0008), "brass", "xXyYz")
    m.box((-0.016, -Y + 0.0205, z0 - 0.024), (0.016, -Y + 0.027, z0 - 0.017), "brass", "xXYzZ")
    for sx in (-0.038, 0.038):
        m.cyl((sx, -Y + 0.0175, z0 - 0.0022), (sx, -Y + 0.0175, z0 - 0.0008), 0.0045, "steel_dark", 8)
    # the hinges' lid halves: a leaf on the back and the middle knuckle
    for hx in HINGE_X:
        m.box((hx - 0.036, Y, H + 0.006), (hx + 0.036, Y + 0.0035, H + 0.044), "brass", "xXYzZ")
        m.box((hx - 0.0125, Y, H + GAP), (hx + 0.0125, Y + 0.007, H + 0.008), "brass_dark", "xXYzZ")
        m.cyl((hx - 0.0125, HINGE.y, HINGE.z), (hx + 0.0125, HINGE.y, HINGE.z), 0.0074, "brass", 10)
        for sx in (-0.024, 0.024):
            m.cyl((hx + sx, Y + 0.0035, H + 0.027), (hx + sx, Y + 0.005, H + 0.027), 0.0045, "steel_dark", 8)
    return m


def drum():
    m = Mesh()
    x0, x1 = -0.218, 0.128
    m.cyl((x0, AXIS.y, AXIS.z), (x1, AXIS.y, AXIS.z), R, "drum", 24, cap="brass_dark")
    for x in (x0, x1):
        m.cyl((x - 0.004, AXIS.y, AXIS.z), (x + 0.004, AXIS.y, AXIS.z), R + 0.0025, "brass", 24, cap="brass_dark")
    m.cyl((-0.246, AXIS.y, AXIS.z), (0.18, AXIS.y, AXIS.z), 0.0055, "steel", 8)
    rng = random.Random(1904)
    for i in range(78):                                        ## the pins: the tune
        x = x0 + 0.012 + (i % 22) * (0.322 / 21)
        a = rng.random() * math.tau
        d = Vector((0, math.cos(a), math.sin(a)))
        m.cyl(Vector((x, AXIS.y, AXIS.z)) + d * (R - 0.001), Vector((x, AXIS.y, AXIS.z)) + d * (R + 0.0036), 0.0021, "brass", 5)
    m.gear((0.148, AXIS.y, AXIS.z), (1, 0, 0), 0.05, 0.009, 22, "brass")
    return m


PINION = Vector((0.148, 0.087, 0.134))                         ## meshes with the cylinder's gear, behind it
FLY = Vector((0.205, 0.098, PLATE_TOP + 0.012))


def pinion():
    m = Mesh()
    d = (Vector((0, PINION.y, PINION.z)) - Vector((0, AXIS.y, AXIS.z))).length
    m.gear(PINION, (1, 0, 0), d - 0.05 * 0.9, 0.009, 9, "steel")
    m.cyl((0.138, PINION.y, PINION.z), (0.162, PINION.y, PINION.z), 0.004, "steel", 8)
    return m


def fly():
    """The governor: a thin upright spindle with two vanes, whirring while it plays."""
    m = Mesh()
    m.cyl(FLY, FLY + Vector((0, 0, 0.075)), 0.0035, "steel", 6)
    for s in (-1, 1):
        m.box((FLY.x + s * 0.004 - (0.022 if s < 0 else 0.0), FLY.y - 0.0012, FLY.z + 0.036),
              (FLY.x + s * 0.004 + (0.022 if s > 0 else 0.0), FLY.y + 0.0012, FLY.z + 0.068), "brass")
    return m


def key():
    m = Mesh()
    m.cyl((0.232, KEY_Y, KEY_Z), (0.405, KEY_Y, KEY_Z), 0.0078, "steel_dark", 8)
    m.cyl((0.372, KEY_Y, KEY_Z), (0.388, KEY_Y, KEY_Z), 0.014, "brass", 10)
    # the bow: two flat loops in one plane
    x0, x1 = 0.4, 0.412
    for s in (-1, 1):
        c = Vector((0, KEY_Y + s * 0.031, KEY_Z))
        n = 12
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            p = lambda a, ry, rz, x: Vector((x, c.y + math.cos(a) * ry, c.z + math.sin(a) * rz))
            o0, o1 = (a0, 0.027, 0.031), (a1, 0.027, 0.031)
            i0, i1 = (a0, 0.013, 0.016), (a1, 0.013, 0.016)
            for x, nx in ((x0, -1), (x1, 1)):
                m.face([p(*o0, x), p(*o1, x), p(*i1, x), p(*i0, x)], "brass", (nx, 0, 0))
            am = (a0 + a1) * 0.5
            rad = Vector((0, math.cos(am), math.sin(am)))
            m.face([p(*o0, x0), p(*o1, x0), p(*o1, x1), p(*o0, x1)], "brass", rad)
            m.face([p(*i0, x0), p(*i1, x0), p(*i1, x1), p(*i0, x1)], "brass_dark", -rad)
    m.cyl((0.396, KEY_Y, KEY_Z), (0.414, KEY_Y, KEY_Z), 0.012, "brass", 10)
    return m


def godot(v):
    return [round(v.x, 5), round(v.z, 5), round(-v.y, 5)]


def main():
    atlas = make_atlas(old_atlas())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    img = bpy.data.images.new("Image_0", SIZE, SIZE, alpha=True)
    img.pixels = atlas[::-1].ravel().tolist()
    img.file_format = "PNG"
    img.pack()
    mat = bpy.data.materials.new("MusicBox")
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.62
    bsdf.inputs["Metallic"].default_value = 0.0
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    body().object("Body", mat)
    lo = lid().object("Lid", mat, HINGE)
    lo.rotation_euler = (-OPEN, 0, 0)                      ## modelled open; the game's swing shuts it by +105 degrees
    key().object("Key", mat, Vector((0.33, KEY_Y, KEY_Z)))
    drum().object("Drum", mat, AXIS)
    pinion().object("Pinion", mat, PINION)
    fly().object("Fly", mat, FLY)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ITEMS, "music_box_parts.glb"), export_format="GLB", use_selection=True)
    data = {
        "Lid": {"type": "hinge", "pivot": godot(HINGE), "axis": [1.0, 0.0, 0.0], "closed": round(OPEN, 5), "offset": [0, 0, 0], "click": True},
        "Key": {"type": "spin", "role": "key", "pivot": godot(Vector((0.33, KEY_Y, KEY_Z))), "axis": [1.0, 0.0, 0.0]},
        "Drum": {"type": "spin", "role": "drum", "pivot": godot(AXIS), "axis": [1.0, 0.0, 0.0]},
        "Pinion": {"type": "spin", "role": "pinion", "pivot": godot(PINION), "axis": [1.0, 0.0, 0.0]},
        "Fly": {"type": "spin", "role": "fly", "pivot": godot(FLY), "axis": [0.0, 1.0, 0.0]},
    }
    with open(os.path.join(ITEMS, "music_box_parts.json"), "w") as f:
        json.dump(data, f, indent=1)
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("music box built: %d triangles" % tris)


main()
