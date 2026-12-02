"""Builds the restoration bench's six hand tools as low-poly GLBs with one shared pixel texture atlas. No external services.

Run:  blender -b -P tools/make_workshop_tools.py        then reimport (godot --headless --path . --import)
Writes assets/handtools/<kind>.glb and assets/handtools/tool_atlas.png.

All shapes below are written in the game's own axes (scripts/bench_tools.gd): the working tip at the origin, +Y up the handle, metres
before the game's SIZE factor. gd() turns them to Blender's Z-up, and the glTF export turns them back. The part names are the ones the
game animates; each part's origin is the tip, except the tweezers' arms, whose origin is the joint at the back (0, ARM, 0).
Material names: "matte" (wood, hair, cloth) and "metal"; the game gives both the atlas.
"""
import bpy, math, os, random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "handtools")
ARM = 0.11                     # the tweezers' joint height
random.seed(5)

# ---- the atlas: 4 x 4 tiles of 32 pixels ------------------------------------------------------------------------------------
TILES = {  # name: (column, row, colour, noise, grain: "" | "wood" | "hair" | "wire" | "cloth" | "worn")
    "dark_wood": (0, 0, (0.27, 0.13, 0.065), 0.10, "wood"), "worn_wood": (1, 0, (0.46, 0.28, 0.14), 0.10, "wood"),
    "brass": (2, 0, (0.55, 0.40, 0.18), 0.10, "worn"), "steel": (3, 0, (0.52, 0.53, 0.54), 0.07, "worn"),
    "dark_steel": (0, 1, (0.23, 0.23, 0.25), 0.10, "worn"), "bristle": (1, 1, (0.86, 0.77, 0.56), 0.07, "hair"),
    "wire": (2, 1, (0.55, 0.42, 0.20), 0.12, "wire"), "cloth": (3, 1, (0.80, 0.67, 0.44), 0.07, "cloth"),
    "cloth_dirty": (0, 2, (0.62, 0.50, 0.32), 0.09, "cloth"), "red_paint": (1, 2, (0.46, 0.10, 0.07), 0.08, "worn"),
    "amber_glass": (2, 2, (0.62, 0.34, 0.07), 0.10, "worn"), "thread": (3, 2, (0.86, 0.78, 0.58), 0.06, "cloth"),
}

def make_atlas():
    size = 128
    px = [0.0] * (size * size * 4)
    for col, row, rgb, noise, grain in TILES.values():
        streak = [random.uniform(-1, 1) for _ in range(32)]
        for y in range(32):
            for x in range(32):
                k = 1.0 + random.uniform(-noise, noise)
                if grain == "wood":
                    k += streak[x] * 0.22
                elif grain == "hair":
                    k += streak[x] * 0.16 - (0.18 if y < 5 else 0.0)
                elif grain == "wire":
                    k += 0.35 if x % 4 == 0 else (-0.35 if x % 4 == 2 else 0.0)
                elif grain == "cloth":
                    k += 0.06 if (x + y) % 2 else -0.06
                elif grain == "worn" and random.random() < 0.06:
                    k -= 0.35
                i = ((row * 32 + y) * size + col * 32 + x) * 4
                px[i:i + 4] = [max(0.0, min(1.0, c * k)) for c in rgb] + [1.0]
    img = bpy.data.images.new("tool_atlas", size, size, alpha=True)
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "tool_atlas.png")
    img.file_format = "PNG"
    img.save()

def uv_in(tile, u, v):
    col, row = TILES[tile][0], TILES[tile][1]
    return ((col + 0.06 + 0.88 * (u % 1.0001)) / 4.0, (row + 0.06 + 0.88 * max(0.0, min(1.0, v))) / 4.0)

# ---- shapes ------------------------------------------------------------------------------------------------------------------
def gd(p, origin):
    x, y, z = p[0] - origin[0], p[1] - origin[1], p[2] - origin[2]
    return (x, -z, y)

class Part:
    def __init__(self, name, origin=(0, 0, 0)):
        self.name, self.origin = name, origin
        self.verts, self.faces, self.uvs, self.mats = [], [], [], []

    def face(self, pts, tile, uvs, metal):
        base = len(self.verts)
        self.verts += [gd(p, self.origin) for p in pts]
        self.faces.append(list(range(base, base + len(pts))))
        self.uvs.append([uv_in(tile, u, v) for u, v in uvs])
        self.mats.append(1 if metal else 0)

    def loft(self, rings, tile, metal=False, n=8, cap=True):
        """Rings along +Y: (y, rx, rz[, cx, cz]); joined, and closed at both ends."""
        def ring(r):
            y, rx, rz = r[:3]
            cx, cz = (r[3], r[4]) if len(r) > 3 else (0.0, 0.0)
            return [(cx + rx * math.cos(2 * math.pi * i / n), y, cz + rz * math.sin(2 * math.pi * i / n)) for i in range(n)]
        rows = [ring(r) for r in rings]
        lo, hi = rings[0][0], rings[-1][0]
        for k in range(len(rows) - 1):
            v0 = (rings[k][0] - lo) / max(hi - lo, 1e-6)
            v1 = (rings[k + 1][0] - lo) / max(hi - lo, 1e-6)
            for i in range(n):
                j = (i + 1) % n
                self.face([rows[k][i], rows[k + 1][i], rows[k + 1][j], rows[k][j]], tile,
                          [(i / n, v0), (i / n, v1), ((i + 1) / n, v1), ((i + 1) / n, v0)], metal)
        if cap:
            for row, flip in ((rows[0], False), (rows[-1], True)):
                pts = row[::-1] if flip else row
                self.face(pts, tile, [(0.5 + 0.4 * math.cos(2 * math.pi * i / n), 0.5 + 0.4 * math.sin(2 * math.pi * i / n)) for i in range(n)], metal)

    def object(self, materials):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.uv_layers.new()
        li = 0
        for f, poly in enumerate(mesh.polygons):
            poly.material_index = self.mats[f]
            for uv in self.uvs[f]:
                layer.data[li].uv = uv
                li += 1
        for m in materials:
            mesh.materials.append(m)
        mesh.validate()
        o = bpy.data.objects.new(self.name, mesh)
        o.location = gd(self.origin, (0, 0, 0))
        bpy.context.scene.collection.objects.link(o)
        return o

# ---- the six tools -----------------------------------------------------------------------------------------------------------
def soft_brush():
    head = Part("head")
    head.loft([(0.005, 0.0044, 0.0036), (0.014, 0.0072, 0.0060), (0.027, 0.0066, 0.0054)], "bristle", n=9)     # the body of the tuft
    for i, (cx, cz, h, r) in enumerate([(0, 0, 0.0, 0.0034), (0.0048, 0, 0.0016, 0.003), (-0.0048, 0, 0.0022, 0.003),
            (0.0024, 0.0036, 0.001, 0.0028), (-0.0024, 0.0036, 0.0026, 0.0028), (0.0024, -0.0036, 0.0018, 0.0028), (-0.0024, -0.0036, 0.0008, 0.0028)]):
        head.loft([(h, r * 0.55, r * 0.55, cx * 1.15, cz * 1.15), (h + 0.007, r * 1.15, r * 1.15, cx, cz), (0.022, r, r, cx * 0.75, cz * 0.75)], "bristle", n=6)
    ferrule = Part("ferrule")
    ferrule.loft([(0.026, 0.0086, 0.0072), (0.028, 0.0094, 0.008), (0.030, 0.0085, 0.0071), (0.039, 0.0085, 0.0071), (0.041, 0.0092, 0.0078), (0.043, 0.0070, 0.0060)], "brass", True, 10)
    handle = Part("handle")
    handle.loft([(0.042, 0.0058, 0.0050), (0.052, 0.0044, 0.0040), (0.068, 0.0052, 0.0048), (0.100, 0.0080, 0.0066), (0.128, 0.0074, 0.0062), (0.143, 0.0052, 0.0046), (0.148, 0.0022, 0.0020)], "dark_wood", n=10)
    handle.loft([(0.134, 0.0072, 0.0062), (0.137, 0.0072, 0.0062)], "brass", True, 10, False)
    return [head, ferrule, handle]

def rust_brush():
    head = Part("head")
    for row in (-1, 1):
        for col in range(-2, 3):
            cx, cz = col * 0.0038, row * 0.0024
            h = random.uniform(0.0, 0.0012)
            head.loft([(h, 0.0007, 0.0007, cx * 1.12, cz * 1.2), (0.012, 0.0016, 0.0016, cx, cz)], "wire", True, 5)
    ferrule = Part("ferrule")      # the block the wires are set in
    ferrule.loft([(0.011, 0.0108, 0.0046), (0.013, 0.0118, 0.0054), (0.021, 0.0112, 0.0052), (0.023, 0.0080, 0.0044)], "dark_steel", True, 8)
    handle = Part("handle")
    handle.loft([(0.022, 0.0074, 0.0042), (0.040, 0.0048, 0.0036), (0.062, 0.0054, 0.0044), (0.095, 0.0070, 0.0052), (0.118, 0.0064, 0.0048), (0.128, 0.0036, 0.0030)], "worn_wood", n=8)
    return [head, ferrule, handle]

def screwdriver():
    blade = Part("blade")          # flat: broad across x, thin through z, square at the tip
    blade.loft([(0.0, 0.0023, 0.00028), (0.004, 0.0021, 0.00055), (0.009, 0.00125, 0.00115)], "steel", True, 4)
    shaft = Part("shaft")
    shaft.loft([(0.008, 0.00125, 0.00125), (0.048, 0.00135, 0.00135)], "steel", True, 7)
    cap = Part("cap")              # the ferrule at the shaft's root and the end button
    cap.loft([(0.046, 0.0027, 0.0027), (0.048, 0.0046, 0.0046), (0.056, 0.0046, 0.0046), (0.058, 0.0040, 0.0040)], "brass", True, 10)
    cap.loft([(0.116, 0.0036, 0.0036), (0.119, 0.0042, 0.0042), (0.123, 0.0022, 0.0022)], "brass", True, 10)
    handle = Part("handle")
    rings = [(0.057, 0.0038), (0.062, 0.0052), (0.067, 0.0043), (0.071, 0.0048), (0.075, 0.0042), (0.079, 0.0050), (0.092, 0.0066), (0.106, 0.0068), (0.114, 0.0058), (0.117, 0.0040)]
    handle.loft([(y, r, r) for y, r in rings], "worn_wood", n=8)
    return [blade, shaft, cap, handle]

def tweezers():
    parts = []
    for name, side in (("arm_a", 1.0), ("arm_b", -1.0)):
        a = Part(name, (0, ARM, 0))
        # (y, half width through x, half depth through z, x centre): open at the tip, meeting at the joint
        pts = [(0.0, 0.00035, 0.0005, 0.0062), (0.012, 0.00055, 0.0011, 0.0058), (0.036, 0.0007, 0.0026, 0.0048), (0.050, 0.0010, 0.0034, 0.0041),
               (0.070, 0.0008, 0.0030, 0.0028), (0.100, 0.0008, 0.0022, 0.0011), (ARM, 0.0009, 0.0020, 0.0007)]
        a.loft([(y, rx * 1.414, rz * 1.414, side * cx, 0.0) for y, rx, rz, cx in pts], "dark_steel", True, 4)
        for k in range(4):         # the grip's ridges
            y = 0.043 + k * 0.0042
            cx = side * (0.0046 - k * 0.0003 + 0.0011)
            a.loft([(y, 0.0004, 0.0034, cx, 0.0), (y + 0.0018, 0.0004, 0.0034, cx, 0.0)], "steel", True, 4)
        a.loft([(ARM - 0.004, 0.0016, 0.0027, side * 0.0006, 0.0), (ARM + 0.004, 0.0010, 0.0022, side * 0.0004, 0.0)], "steel", True, 6)
        parts.append(a)
    return parts

def oiler():
    spout = Part("spout")          # a long needle, its bead at the very tip
    spout.loft([(0.0, 0.00045, 0.00045), (0.0022, 0.00095, 0.00095), (0.0036, 0.0005, 0.0005), (0.022, 0.0007, 0.0007), (0.044, 0.0017, 0.0017), (0.050, 0.0030, 0.0030)], "brass", True, 7)
    body = Part("body")            # the reservoir
    body.loft([(0.049, 0.0050, 0.0050), (0.052, 0.0128, 0.0128), (0.056, 0.0146, 0.0146), (0.068, 0.0138, 0.0138), (0.076, 0.0095, 0.0095), (0.079, 0.0045, 0.0045)], "red_paint", True, 10)
    body.loft([(0.054, 0.0149, 0.0149), (0.057, 0.0149, 0.0149)], "brass", True, 10, False)
    thumb = Part("thumb")
    thumb.loft([(0.078, 0.0050, 0.0050), (0.081, 0.0042, 0.0042), (0.083, 0.0088, 0.0088), (0.0862, 0.0080, 0.0080), (0.0875, 0.0030, 0.0030)], "brass", True, 10)
    return [spout, body, thumb]

def cloth():
    """A folded chamois: layered sheets with uneven edges, the top one rucked up where it's held. Flat side down at y = 0."""
    def sheet(part, y, w, d, th, tile, lift, shift):
        n = 5
        top, bot = [], []
        for j in range(n + 1):
            for i in range(n + 1):
                fx, fz = i / n - 0.5, j / n - 0.5
                edge = i in (0, n) or j in (0, n)
                jx = random.uniform(-0.0022, 0.0022) if edge else random.uniform(-0.001, 0.001)
                jz = random.uniform(-0.0022, 0.0022) if edge else random.uniform(-0.001, 0.001)
                hump = lift * max(0.0, 1.0 - 4.5 * (fx * fx + fz * fz)) + (0.0 if edge else random.uniform(-0.0008, 0.0014))
                x, z = fx * w + jx + shift[0], fz * d + jz + shift[1]
                bot.append((x, y + hump * 0.5, z))
                top.append((x, y + th + hump, z))
        def uv(i, j):
            return (i / n * 0.99, j / n)
        for j in range(n):
            for i in range(n):
                a, b, c, e = j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i
                q = [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)]
                part.face([top[a], top[e], top[c], top[b]], tile, [q[0], q[3], q[2], q[1]], False)
                part.face([bot[a], bot[b], bot[c], bot[e]], tile, q, False)
        rim = [i for i in range(n + 1)] + [j * (n + 1) + n for j in range(1, n + 1)] + [n * (n + 1) + i for i in range(n - 1, -1, -1)] + [j * (n + 1) for j in range(n - 1, 0, -1)]
        for k in range(len(rim)):
            a, b = rim[k], rim[(k + 1) % len(rim)]
            part.face([top[a], top[b], bot[b], bot[a]], "cloth_dirty", [(0, 1), (1, 1), (1, 0), (0, 0)], False)
    pad = Part("pad")
    sheet(pad, 0.0, 0.050, 0.040, 0.0028, "cloth_dirty", 0.0006, (0, 0))
    sheet(pad, 0.0034, 0.046, 0.037, 0.0028, "cloth", 0.0016, (0.0015, -0.001))
    bunch = Part("bunch")
    sheet(bunch, 0.0072, 0.034, 0.030, 0.0026, "cloth", 0.0125, (-0.003, 0.002))
    corner = Part("corner")
    sheet(corner, 0.0068, 0.018, 0.014, 0.002, "cloth", 0.004, (0.019, -0.011))
    return [pad, bunch, corner]

# ---- the four tools of the mechanical, advanced and precision kits ---------------------------------------------------------
PL = 0.09                      # the pliers' joint height

def pliers():
    """Small padded precision pliers: two steel arms crossing at a joint, wooden grips, soft pads in the jaws. Arms' origin is the joint."""
    parts = []
    for name, side in (("arm_a", 1.0), ("arm_b", -1.0)):
        a = Part(name, (0, PL, 0))
        jaw = [(0.0, 0.0010, 0.0016, 0.0050), (0.010, 0.0013, 0.0022, 0.0050), (0.028, 0.0016, 0.0030, 0.0044), (0.050, 0.0016, 0.0030, 0.0030),
               (0.070, 0.0014, 0.0026, 0.0014), (PL, 0.0014, 0.0024, 0.0006)]
        a.loft([(y, rx * 1.414, rz * 1.414, side * cx, 0.0) for y, rx, rz, cx in jaw], "dark_steel", True, 4)
        a.loft([(0.0, 0.0006, 0.0014, side * 0.0030, 0.0), (0.012, 0.0006, 0.0018, side * 0.0030, 0.0)], "cloth_dirty", False, 4)    # the padded face
        a.loft([(PL, 0.0018, 0.0030, side * 0.0006, 0.0), (PL + 0.009, 0.0026, 0.0040, side * 0.0010, 0.0), (PL + 0.034, 0.0038, 0.0048, side * 0.0040, 0.0),
                (PL + 0.052, 0.0030, 0.0040, side * 0.0066, 0.0)], "dark_wood", False, 6)                                                 # the grip
        a.loft([(PL - 0.003, 0.0020, 0.0034, side * 0.0, 0.0), (PL + 0.003, 0.0020, 0.0034, side * 0.0, 0.0)], "brass", True, 8)         # the joint's rivet
        parts.append(a)
    return parts

def needle_thread():
    """A steel needle with its thread trailing to a small wooden spool. Tip at the origin."""
    needle = Part("needle")
    needle.loft([(0.0, 0.00018, 0.00018), (0.010, 0.00045, 0.00045), (0.060, 0.00055, 0.00055), (0.068, 0.0007, 0.0004), (0.074, 0.0007, 0.0004)], "steel", True, 5)
    thread = Part("thread")
    for i, (y0, y1, cx) in enumerate([(0.066, 0.086, 0.0010), (0.086, 0.104, 0.0040), (0.104, 0.118, 0.0070)]):
        thread.loft([(y0, 0.00055, 0.00055, cx - 0.0018, 0.0), (y1, 0.00055, 0.00055, cx + 0.0018, 0.0)], "thread", False, 4)
    spool = Part("spool")
    spool.loft([(0.114, 0.0070, 0.0070, 0.0090, 0.0), (0.116, 0.0100, 0.0100, 0.0090, 0.0), (0.128, 0.0046, 0.0046, 0.0090, 0.0), (0.142, 0.0100, 0.0100, 0.0090, 0.0),
                (0.144, 0.0070, 0.0070, 0.0090, 0.0)], "worn_wood", False, 8)
    spool.loft([(0.118, 0.0052, 0.0052, 0.0090, 0.0), (0.140, 0.0052, 0.0052, 0.0090, 0.0)], "thread", False, 8, False)
    return [needle, thread, spool]

def adhesive():
    """A small amber glass bottle with a worn wooden cap and a short applicator brush. The brush tip is the origin."""
    brush = Part("brush")
    brush.loft([(0.0, 0.0012, 0.0012), (0.004, 0.0030, 0.0030), (0.014, 0.0028, 0.0028)], "bristle", False, 7)
    brush.loft([(0.014, 0.0017, 0.0017), (0.030, 0.0012, 0.0012), (0.062, 0.0012, 0.0012)], "steel", True, 6)
    bottle = Part("bottle")
    bottle.loft([(0.060, 0.0060, 0.0060), (0.064, 0.0110, 0.0110), (0.070, 0.0150, 0.0150), (0.104, 0.0150, 0.0150), (0.110, 0.0110, 0.0110), (0.114, 0.0070, 0.0070)], "amber_glass", False, 10)
    cap = Part("cap")
    cap.loft([(0.113, 0.0080, 0.0080), (0.116, 0.0100, 0.0100), (0.130, 0.0100, 0.0100), (0.133, 0.0086, 0.0086)], "dark_wood", False, 10)
    return [brush, bottle, cap]

def case_opener():
    """A short broad blunt steel blade in a small wooden handle (distinct from the screwdriver's narrow tip). Tip at the origin."""
    blade = Part("blade")
    blade.loft([(0.0, 0.0050, 0.00030), (0.006, 0.0056, 0.00055), (0.030, 0.0050, 0.00085), (0.046, 0.0040, 0.0012)], "steel", True, 4)
    cap = Part("cap")
    cap.loft([(0.044, 0.0030, 0.0030), (0.048, 0.0056, 0.0056), (0.056, 0.0056, 0.0056), (0.059, 0.0044, 0.0044)], "brass", True, 10)
    handle = Part("handle")
    rings = [(0.058, 0.0050), (0.066, 0.0066), (0.076, 0.0072), (0.092, 0.0078), (0.104, 0.0070), (0.110, 0.0050), (0.112, 0.0030)]
    handle.loft([(y, r, r * 0.92) for y, r in rings], "dark_wood", n=8)
    return [blade, cap, handle]

def main():
    os.makedirs(OUT, exist_ok=True)
    for build in (soft_brush, cloth, screwdriver, tweezers, oiler, rust_brush, pliers, needle_thread, adhesive, case_opener):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if build is soft_brush:
            make_atlas()
        materials = [bpy.data.materials.new("matte"), bpy.data.materials.new("metal")]
        parts = build()
        for p in parts:
            p.object(materials)
        tris = sum(len(f) - 2 for p in parts for f in p.faces)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, build.__name__ + ".glb"), export_format="GLB", export_yup=True)
        print("TOOL", build.__name__, "triangles", tris)

main()
