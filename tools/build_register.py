"""The shop's cash register: a brass-fronted mechanical till of the old kind. A wooden plinth with a cash drawer that slides out,
a sloped bank of round ivory keys in four rows, a price window under a brass crest, a side crank and decorative panels.

Its front (keys, drawer) faces -x, toward you behind the counter. Writes assets/shop/cash_register.glb with Body, Drawer and Crank
(the game opens the drawer, turns the crank and writes the amount in the window: scripts/shop.gd ring_up).
Run:  blender -b -P tools/build_register.py
"""
import bpy, math, os
import numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "shop", "cash_register.glb")
SIZE = 256
SWATCH = {}                                     ## name -> (x, y) of its 56 px square


def atlas():
    rng = np.random.default_rng(1956)
    a = np.ones((SIZE, SIZE, 4), dtype=np.float32)
    colours = {"wood": (78, 40, 22), "brass": (188, 146, 70), "brass_dark": (112, 82, 40), "enamel": (62, 26, 22),
               "ivory": (224, 212, 180), "black": (18, 12, 9), "steel": (134, 132, 128), "red": (140, 40, 30),
               "window": (40, 34, 24), "wood_dark": (46, 24, 14)}
    for i, (name, rgb) in enumerate(colours.items()):
        x, y = (i % 4) * 64, (i // 4) * 64
        n = np.kron(rng.random((8, 8)), np.ones((8, 8)))
        for c in range(3):
            a[y:y + 64, x:x + 64, c] = np.clip(rgb[c] / 255.0 * (1.0 + (n - 0.5) * 0.24), 0, 1)
        SWATCH[name] = (x + 4, y + 4)
    return a


class Mesh:
    def __init__(self):
        self.v, self.f, self.uv = [], [], []

    def poly(self, pts, colour, out):
        pts = [Vector(p) for p in pts]
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(Vector(out)) < 0:
            pts.reverse()
        x, y = SWATCH[colour]
        base = len(self.v)
        self.v.extend(pts)
        self.f.append(list(range(base, base + len(pts))))
        n = len(pts)
        self.uv.append([((x + 28 + 26 * math.cos(math.tau * i / n)) / SIZE, 1.0 - (y + 28 + 26 * math.sin(math.tau * i / n)) / SIZE)
                        for i in range(n)])

    def prism(self, side, z0, z1, colour):
        """A shape in the (x, z-up) plane, given as (x, height) corners, run across the till from y = z0 to z1."""
        a = [(x, z0, h) for x, h in side]
        b = [(x, z1, h) for x, h in side]
        mid = sum((Vector(p) for p in a + b), Vector()) / (2 * len(side))
        for ring, d in ((a, -1), (b, 1)):
            self.poly(ring, colour, (0, d, 0))
        for i in range(len(side)):
            j = (i + 1) % len(side)
            q = [a[i], a[j], b[j], b[i]]
            c = sum((Vector(p) for p in q), Vector()) / 4
            self.poly(q, colour, c - Vector((mid.x, c.y, mid.z)))

    def box(self, lo, hi, colour):
        self.prism([(lo[0], lo[2]), (hi[0], lo[2]), (hi[0], hi[2]), (lo[0], hi[2])], lo[1], hi[1], colour)

    def cyl(self, a, b, r, colour, n=10):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        s = axis.orthogonal().normalized()
        t = axis.cross(s)
        ring = lambda c: [c + (s * math.cos(math.tau * i / n) + t * math.sin(math.tau * i / n)) * r for i in range(n)]
        ra, rb = ring(a), ring(b)
        for i in range(n):
            j = (i + 1) % n
            self.poly([ra[i], ra[j], rb[j], rb[i]], colour, (ra[i] + ra[j]) * 0.5 - a)
        self.poly(ra, colour, -axis)
        self.poly(rb, colour, axis)

    def object(self, name, mat, origin=Vector((0, 0, 0))):
        me = bpy.data.meshes.new(name)
        me.from_pydata([v - origin for v in self.v], [], self.f)
        lay = me.uv_layers.new(name="UVMap")
        for p, uvs in zip(me.polygons, self.uv):
            for li, uv in zip(p.loop_indices, uvs):
                lay.data[li].uv = uv
        me.materials.append(mat)
        me.update()
        o = bpy.data.objects.new(name, me)
        o.location = origin
        bpy.context.scene.collection.objects.link(o)


def body():
    m = Mesh()
    W = 0.12                                                   # half width (across)
    # the plinth round the drawer: top, bottom, sides and back, open at the front
    m.box((-0.108, -W - 0.008, 0.062), (0.108, W + 0.008, 0.074), "wood")
    m.box((-0.108, -W - 0.008, 0.0), (0.108, W + 0.008, 0.01), "wood_dark")
    for s in (-1, 1):
        m.box((-0.105, min(s * (W - 0.004), s * (W + 0.006)), 0.01), (0.105, max(s * (W - 0.004), s * (W + 0.006)), 0.062), "wood")
        for fx in (-0.094, 0.094):
            m.cyl((fx, s * (W - 0.008), -0.006), (fx, s * (W - 0.008), 0.0), 0.011, "brass_dark", 8)
    m.box((0.095, -W + 0.004, 0.01), (0.106, W - 0.004, 0.062), "wood")
    # the case: a sloped key bank rising to the tall back
    m.prism([(-0.095, 0.074), (0.095, 0.074), (0.095, 0.19), (0.03, 0.19), (0.012, 0.15), (-0.095, 0.092)], -W + 0.012, W - 0.012, "enamel")
    for s in (-1, 1):                                          # brass side panels with a raised border and a boss
        y = s * (W - 0.012)
        o = s * 0.0035
        m.box((-0.02, min(y, y + o), 0.086), (0.082, max(y, y + o), 0.144), "brass")
        m.box((-0.012, min(y, y + o * 1.6), 0.094), (0.074, max(y, y + o * 1.6), 0.136), "brass_dark")
        m.cyl((0.031, y, 0.115), (0.031, y + o * 2.6, 0.115), 0.016, "brass", 12)
        m.box((-0.096, min(y, y + o), 0.074), (0.097, max(y, y + o), 0.08), "brass")
    # keys: four rows up the slope, six across, each on a stem with a brass collar and an ivory (or red) cap
    a, b = Vector((-0.095, 0.0, 0.092)), Vector((0.012, 0.0, 0.15))
    slope = (b - a).normalized()
    up = Vector((-slope.z, 0.0, slope.x))
    for row in range(4):
        for col in range(6):
            p = a.lerp(b, 0.14 + row * 0.235) + Vector((0, -0.075 + col * 0.03, 0))
            top = p + up * 0.02
            m.cyl(p, top, 0.0026, "steel", 6)
            m.cyl(top, top + up * 0.003, 0.0105, "brass", 10)
            m.cyl(top + up * 0.003, top + up * 0.0065, 0.0086, "red" if col == 5 else "ivory", 10)
    # the price window: a framed dark pane facing you, under a brass cornice and crest
    m.box((0.02, -W + 0.016, 0.19), (0.09, W - 0.016, 0.245), "enamel")
    m.box((0.014, -0.082, 0.196), (0.021, 0.082, 0.24), "brass")
    m.box((0.012, -0.072, 0.201), (0.0145, 0.072, 0.235), "window")
    m.box((0.01, -W + 0.006, 0.245), (0.098, W - 0.006, 0.254), "brass")
    m.prism([(0.03, 0.254), (0.075, 0.254), (0.066, 0.268), (0.039, 0.268)], -0.07, 0.07, "brass_dark")
    for yy, r in ((-0.045, 0.008), (0.0, 0.013), (0.045, 0.008)):
        m.cyl((0.0525, yy, 0.266), (0.0525, yy, 0.278), r, "brass", 10)
    # the crank's boss on the right side
    m.cyl((0.045, -W + 0.012, 0.13), (0.045, -W - 0.004, 0.13), 0.014, "brass", 10)
    return m


def drawer():
    m = Mesh()
    W = 0.114
    m.box((-0.113, -W + 0.002, 0.012), (-0.099, W - 0.002, 0.06), "wood")                  # front
    m.box((-0.116, -0.085, 0.02), (-0.113, 0.085, 0.052), "brass_dark")
    m.cyl((-0.123, -0.03, 0.036), (-0.123, 0.03, 0.036), 0.0045, "brass", 8)
    for y in (-0.03, 0.03):
        m.cyl((-0.123, y, 0.036), (-0.114, y, 0.036), 0.0035, "brass", 6)
    m.cyl((-0.1165, 0.07, 0.036), (-0.113, 0.07, 0.036), 0.006, "black", 8)                # the lock
    m.box((-0.099, -W + 0.006, 0.014), (0.08, W - 0.006, 0.018), "wood_dark")              # tray
    for s in (-1, 1):
        m.box((-0.099, min(s * (W - 0.01), s * (W - 0.006)), 0.018), (0.08, max(s * (W - 0.01), s * (W - 0.006)), 0.048), "wood")
    for y in (-0.066, -0.022, 0.022, 0.066):
        m.box((-0.099, y - 0.0015, 0.018), (0.02, y + 0.0015, 0.042), "wood")
    m.box((0.02, -W + 0.01, 0.018), (0.024, W - 0.01, 0.042), "wood")
    for i, y in enumerate((-0.088, -0.044, 0.0, 0.044, 0.088)):                            # coins and folded notes
        for k in range(3 - (i % 2)):
            m.cyl((0.045 + k * 0.006, y + (k % 2) * 0.004, 0.018 + k * 0.003), (0.045 + k * 0.006, y + (k % 2) * 0.004, 0.0205 + k * 0.003),
                  0.011, "brass" if i % 2 == 0 else "steel", 8)
        m.box((-0.075, y - 0.016, 0.018), (-0.01, y + 0.016, 0.022 + (i % 3) * 0.002), "ivory")
    return m


def crank():
    m = Mesh()
    c = Vector((0.045, -0.126, 0.13))
    m.cyl(c + Vector((0, 0.006, 0)), c + Vector((0, -0.006, 0)), 0.008, "steel", 8)
    m.cyl(c, c + Vector((-0.012, 0, -0.045)), 0.0042, "brass", 6)
    m.cyl(c + Vector((-0.012, 0.002, -0.045)), c + Vector((-0.012, -0.022, -0.045)), 0.0072, "wood_dark", 8)
    return m, c


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    px = atlas()
    img = bpy.data.images.new("till", SIZE, SIZE, alpha=True)
    img.pixels = px[::-1].ravel().tolist()
    img.file_format = "PNG"
    img.pack()
    mat = bpy.data.materials.new("Till")
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.5
    bsdf.inputs["Metallic"].default_value = 0.3
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    body().object("Body", mat)
    drawer().object("Drawer", mat)
    m, c = crank()
    m.object("Crank", mat, c)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True)
    print("cash register built: %d triangles" % sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons))


main()
