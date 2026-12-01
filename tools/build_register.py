"""The shop's cash register. Its body is the Meshy model made from the owner's image (art_src/register/register_body_meshy.glb:
meshy-t2.5, 5,000 polygons asked); everything that moves is built here to fit it: twenty keys in a ten-key adding machine's layout,
each a part of its own that can be pressed, the drawer that slides out of its slot, and the crank on the side hub.

Its front (keys, drawer) faces -x. Writes assets/shop/cash_register.glb with Body, Drawer, Crank and Key_*.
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
    colours = {"wood": (104, 46, 30), "brass": (178, 122, 52), "brass_dark": (114, 76, 34), "enamel": (88, 22, 28),
               "ivory": (224, 212, 180), "black": (18, 12, 9), "steel": (134, 132, 128), "red": (140, 40, 30),
               "window": (40, 34, 24), "wood_dark": (54, 24, 16), "green": (150, 160, 120)}
    for i, (name, rgb) in enumerate(colours.items()):
        x, y = (i % 4) * 64, (i // 4) * 64
        n = np.kron(rng.random((8, 8)), np.ones((8, 8)))
        for c in range(3):
            a[y:y + 64, x:x + 64, c] = np.clip(rgb[c] / 255.0 * (1.0 + (n - 0.5) * 0.24), 0, 1)
        SWATCH[name] = (x + 4, y + 4)
    # the key caps: each key's figure or sign on its own colour (32 px squares, in the free rows under the plain colours)
    for i, (name, mark, cap, ink) in enumerate(CAPS):
        x, y = ((i % 8) * 32, 192 + (i // 8) * 32) if i < 16 else (192 + ((i - 16) % 2) * 32, 128 + ((i - 16) // 2) * 32)
        ground, pen = INKS[cap][0], INKS[cap][1] if ink is None else ink
        for ch in range(3):
            a[y:y + 32, x:x + 32, ch] = ground[ch] / 255.0
        rows = glyph(mark)
        px, py = (4, 4) if len(rows[0]) <= 5 else ((3, 4) if len(rows[0]) <= 7 else (2, 3))      # (two letters stand taller than wide)
        ox, oy = x + 16 - len(rows[0]) * px // 2, y + 16 - len(rows) * py // 2
        for gy, line in enumerate(rows):
            for gx, bit in enumerate(line):
                if bit == "1":
                    a[oy + gy * py:oy + (gy + 1) * py, ox + gx * px:ox + (gx + 1) * px, :3] = np.array(pen) / 255.0
        SWATCH["cap_" + name] = (x, y)
    return a


INKS = {"ivory": ((228, 217, 186), (22, 15, 11)), "black": ((28, 20, 17), (232, 218, 178)), "red": ((150, 40, 30), (244, 230, 196))}
# name (the game's), what is written on it, its colour
CAPS = [(d, d, "ivory", None) for d in "0123456789"] + [("00", "00", "ivory", None), ("dot", ".", "ivory", None),
        ("add", "+", "black", None), ("sub", "-", "black", None), ("mul", "x", "black", None), ("div", "/", "black", None),
        ("eq", "=", "red", None), ("clear", "C", "red", None), ("back", "<", "black", None), ("ns", "NS", "black", None)]
# the keys as they sit, from the back row to the front, left to right: a ten-key adding machine's figures, 7 8 9 at the top
LAYOUT = [["7", "8", "9", "div", "clear"], ["4", "5", "6", "mul", "back"], ["1", "2", "3", "sub", "ns"], ["0", "00", "dot", "add", "eq"]]
SIGNS = {"0": "111 101 101 101 111", "1": "010 110 010 010 111", "2": "111 001 111 100 111", "3": "111 001 111 001 111",
         "4": "101 101 111 001 001", "5": "111 100 111 001 111", "6": "111 100 111 101 111", "7": "111 001 001 010 010",
         "8": "111 101 111 101 111", "9": "111 101 111 001 111", ".": "000 000 000 000 010", "+": "000 010 111 010 000",
         "-": "000 000 111 000 000", "x": "10001 01010 00100 01010 10001", "/": "010 000 111 000 010", "=": "000 111 000 111 000",
         "C": "111 100 100 100 111", "<": "0011000 0110000 1111111 0110000 0011000", "N": "1001 1101 1011 1001 1001", "S": "0111 1000 0110 0001 1110"}


def glyph(mark):
    """A key's marking as rows of bits, its letters side by side."""
    parts = [SIGNS[ch].split() for ch in mark]
    return ["0".join(p[i] for p in parts) for i in range(5)]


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

    def face(self, centre, r, forward, right, swatch, n=12):
        """A key's top: a disc with its swatch laid flat over it, the figure upright to whoever sits at the keys."""
        pts = [centre + (right * math.cos(math.tau * i / n) + forward * math.sin(math.tau * i / n)) * r for i in range(n)]
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(forward.cross(right) * -1.0) < 0:
            pts.reverse()
        x, y = SWATCH[swatch]
        base = len(self.v)
        self.v.extend(pts)
        self.f.append(list(range(base, base + n)))
        self.uv.append([((x + 16 + 15 * (p - centre).dot(right) / r) / SIZE, 1.0 - (y + 16 - 15 * (p - centre).dot(forward) / r) / SIZE) for p in pts])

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
        return o


def body():
    """The Meshy body (made from the owner's image: art_src/register), brought to the game's size and turned to face -x. Its measures,
    taken from the model: 0.256 wide, 0.311 tall; the key panel slopes from (-0.095, 0.115) to (-0.012, 0.178); the drawer's slot is
    0.2 wide, from 0.025 to 0.065 up, 0.059 deep behind a front at x -0.114; the window's face is at x 0.041; the side hubs at 0.127 up."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art_src", "register", "register_body_meshy.glb"))
    o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    world = o.matrix_world.copy()
    o.parent = None
    o.matrix_world.identity()
    vs = [world @ v.co for v in o.data.vertices]
    lo = Vector(map(min, zip(*vs)))
    hi = Vector(map(max, zip(*vs)))
    k = 0.256 / (hi.x - lo.x)
    for v, p in zip(o.data.vertices, vs):
        v.co = ((p.y - (lo.y + hi.y) / 2) * k, -(p.x - (lo.x + hi.x) / 2) * k, (p.z - lo.z) * k)
    o.name = o.data.name = "Body"
    mat = o.data.materials[0]
    mat.name = "RegisterBody"
    nt = mat.node_tree
    tex = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
    img = tex.image
    for n in [n for n in nt.nodes if n.type == "TEX_IMAGE" and n != tex]:
        nt.nodes.remove(n)
    img.scale(1024, 1024)                                       # (enough at its size on screen, and a smaller download)
    img.name = "body"
    img.pack()
    bsdf = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
    for socket, value in (("Roughness", 0.55), ("Metallic", 0.2)):
        for link in list(bsdf.inputs[socket].links):
            nt.links.remove(link)
        bsdf.inputs[socket].default_value = value
    for e in [e for e in bpy.context.scene.objects if e.type != "MESH"]:
        bpy.data.objects.remove(e)


def bed():
    """The slope the keys stand on: its low and high ends, the way up it, and straight out of it."""
    a, b = Vector((-0.095, 0.0, 0.115)), Vector((-0.012, 0.0, 0.1778))
    slope = (b - a).normalized()
    return a, b, slope, Vector((-slope.z, 0.0, slope.x))


def keys(mat):
    """Each key its own part, named for what it does, its origin at the foot of its stem and its local z straight out of the bed, so
    the game can press it."""
    a, b, slope, up = bed()
    tilt = math.atan2(up.x, up.z)
    forward, right = Vector((1, 0, 0)), Vector((0, -1, 0))              # in the key's own frame
    for r_index, row in enumerate(reversed(LAYOUT)):                    # (the front row first: low on the slope)
        for col, name in enumerate(row):
            m = Mesh()
            r = 0.0118
            cap = [c for c in CAPS if c[0] == name][0][2]
            m.cyl((0, 0, -0.002), (0, 0, 0.012), 0.0028, "steel", 6)
            m.cyl((0, 0, 0.0004), (0, 0, 0.003), 0.005, "brass_dark", 8)
            m.cyl((0, 0, 0.012), (0, 0, 0.0155), r + 0.0012, "brass", 14)
            m.cyl((0, 0, 0.0155), (0, 0, 0.0182), r - 0.0006, cap if cap != "red" else "red", 14)
            m.face(Vector((0, 0, 0.01835)), r - 0.0012, forward, right, "cap_" + name, 14)
            p = a.lerp(b, 0.14 + r_index * 0.24) + Vector((0, 0.0668 - col * 0.0334, 0))
            o = m.object("Key_" + name, mat)
            o.location = p
            o.rotation_euler = (0.0, tilt, 0.0)


def drawer():
    """The drawer in the body's slot. Its tray runs on back past the slot's back wall, so it never shows a gap pulled out."""
    m = Mesh()
    W = 0.0985
    m.box((-0.1175, -W, 0.0262), (-0.108, W, 0.0642), "wood")                              # front
    m.box((-0.1195, -0.088, 0.031), (-0.1175, 0.088, 0.0595), "wood_dark")
    m.box((-0.1205, -0.083, 0.0345), (-0.1195, 0.083, 0.056), "wood")
    m.cyl((-0.128, -0.028, 0.045), (-0.128, 0.028, 0.045), 0.0042, "brass", 8)
    for y in (-0.028, 0.028):
        m.cyl((-0.128, y, 0.045), (-0.1195, y, 0.045), 0.0034, "brass", 6)
    m.cyl((-0.1225, 0.062, 0.045), (-0.1195, 0.062, 0.045), 0.0055, "black", 8)            # the lock
    m.box((-0.108, -W + 0.003, 0.027), (-0.018, W - 0.003, 0.030), "wood_dark")            # tray
    for s in (-1, 1):
        m.box((-0.108, min(s * (W - 0.007), s * (W - 0.003)), 0.030), (-0.018, max(s * (W - 0.007), s * (W - 0.003)), 0.055), "wood")
    for y in (-0.057, -0.019, 0.019, 0.057):
        m.box((-0.108, y - 0.0014, 0.030), (-0.05, y + 0.0014, 0.05), "wood")
    m.box((-0.052, -W + 0.007, 0.030), (-0.048, W - 0.007, 0.05), "wood")
    for i, y in enumerate((-0.076, -0.038, 0.0, 0.038, 0.076)):                           # coins at the front, folded notes behind
        for k in range(3 - (i % 2)):
            m.cyl((-0.093 + k * 0.008, y + (k % 2) * 0.004, 0.030 + k * 0.003), (-0.093 + k * 0.008, y + (k % 2) * 0.004, 0.0326 + k * 0.003),
                  0.0105, "brass" if i % 2 == 0 else "steel", 8)
        m.box((-0.072, y - 0.014, 0.030), (-0.054, y + 0.014, 0.034 + (i % 3) * 0.002), "green")
    return m


def crank():
    m = Mesh()
    c = Vector((0.038, -0.125, 0.127))                                                     # on the right side's hub
    m.cyl(c + Vector((0, 0.006, 0)), c + Vector((0, -0.007, 0)), 0.0075, "steel", 8)
    m.cyl(c + Vector((0, -0.005, 0)), c + Vector((-0.012, -0.005, -0.043)), 0.0042, "brass", 6)
    m.cyl(c + Vector((-0.012, -0.003, -0.043)), c + Vector((-0.012, -0.025, -0.043)), 0.0068, "wood_dark", 8)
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
    body()
    drawer().object("Drawer", mat)
    keys(mat)
    m, c = crank()
    m.object("Crank", mat, c)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True)
    print("cash register built: %d triangles" % sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons))


main()
