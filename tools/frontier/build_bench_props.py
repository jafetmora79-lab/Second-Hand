"""The few bench things the frontier restorations need that the shop didn't have: a tin of polishing compound, a spool of waxed
thread with a needle, a stitching awl and a pair of pliers. 1956 hand tools: tin, steel, brass, wood. Low-poly, 32 px pixel
textures. Origins: the tin and spool stand on their base; needle, awl and pliers have their working tip at the origin, +Z up.

blender -b --factory-startup -P tools/frontier/build_bench_props.py
"""
import bpy, bmesh, math, os, random
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "frontier", "bench")
BLEND = os.path.join(ROOT, "art_src", "frontier", "blend", "bench_props.blend")
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(1956)

def material(name, colour, spread, rough, metal, streak=1):
    img = bpy.data.images.new(name, 32, 32)
    px = []
    cells = {}
    for y in range(32):
        for x in range(32):
            key = (x // (2 * streak), y // 2)
            if key not in cells:
                cells[key] = rng.uniform(-spread, spread)
            d = cells[key] + rng.uniform(-spread, spread) * 0.3
            px += [min(max(c + d, 0), 1) for c in colour] + [1.0]
    img.pixels = px
    img.pack()
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    bsdf = nodes["Principled BSDF"]
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m

STEEL = material("steel", (0.46, 0.45, 0.43), 0.09, 0.42, 0.6)
BRASS = material("brass", (0.66, 0.49, 0.2), 0.09, 0.4, 0.55)
WOOD = material("wood", (0.4, 0.22, 0.1), 0.08, 0.65, 0.0, 4)
TIN = material("tinplate", (0.3, 0.34, 0.27), 0.05, 0.5, 0.35)
LABEL = material("label", (0.78, 0.68, 0.46), 0.05, 0.8, 0.0)
ROUGE = material("rouge", (0.46, 0.13, 0.08), 0.06, 0.9, 0.0)
THREAD = material("thread", (0.74, 0.55, 0.3), 0.1, 0.85, 0.0, 6)
LEATHER = material("leather", (0.24, 0.11, 0.05), 0.07, 0.8, 0.0)

class Builder:
    def __init__(self, name):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []
        self.name = name

    def slot(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def loft(self, rings, mat, cap=True):
        """Joins equal rings of points; caps the ends."""
        vs = [[self.bm.verts.new(p) for p in r] for r in rings]
        n = len(rings[0])
        faces = []
        for a, b in zip(vs, vs[1:]):
            faces += [self.bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])) for k in range(n)]
        if cap:
            faces += [self.bm.faces.new(vs[0]), self.bm.faces.new(vs[-1])]
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        i = self.slot(mat)
        for f in faces:
            f.material_index = i
            for lp in f.loops:
                p = lp.vert.co
                lp[self.uv].uv = ((math.atan2(p.y, p.x) / math.tau + 0.5) * 3 + p.x * 8, p.z * 18 + p.y * 8)

    def turned(self, profile, mat, sides=10, centre=(0, 0)):
        """A turned shape: profile of (radius, height)."""
        self.loft([[(centre[0] + r * math.cos(math.tau * k / sides), centre[1] + r * math.sin(math.tau * k / sides), z)
                    for k in range(sides)] for r, z in profile], mat)

    def bar(self, path, sizes, mat, sides=6):
        """A rod along `path` (in the x-z plane mostly), its radius at each point."""
        rings = []
        for i, p in enumerate(path):
            d = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
            side = d.orthogonal().normalized()
            other = d.cross(side)
            rings.append([tuple(Vector(p) + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * sizes[i]) for k in range(sides)])
        self.loft(rings, mat)

    def finish(self, at):
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(self.name, me)
        o.location = at
        bpy.context.scene.collection.objects.link(o)
        return o

# the tin: a shallow round tin standing open, red compound in it, its lid leaning against it
b = Builder("Tin")
b.turned([(0.030, 0.0), (0.032, 0.002), (0.032, 0.018), (0.034, 0.019), (0.034, 0.021), (0.029, 0.021), (0.029, 0.014)], TIN, 14)
b.turned([(0.028, 0.012), (0.028, 0.0165), (0.012, 0.0175)], ROUGE, 14)
b.turned([(0.0325, 0.004), (0.0325, 0.015)], LABEL, 14)
lid = [[(0.047 + 0.006 * z / 0.008 + 0.0, r * math.cos(math.tau * k / 14), 0.033 + r * math.sin(math.tau * k / 14)) for k in range(14)] for r, z in ((0.033, 0.0), (0.033, 0.006))]
b.loft([[(x, y, z) for x, y, z in ring] for ring in lid], TIN)
tin = b.finish((0, 0, 0))

# the spool: two wooden flanges, thread wound between
b = Builder("Spool")
b.turned([(0.016, 0.0), (0.016, 0.004), (0.008, 0.005)], WOOD)
b.turned([(0.012, 0.005), (0.0135, 0.008), (0.0135, 0.026), (0.012, 0.029)], THREAD)
b.turned([(0.008, 0.029), (0.016, 0.030), (0.016, 0.034)], WOOD)
b.bar([(0.0135, 0, 0.012), (0.026, 0, 0.004), (0.036, 0.004, 0.001)], [0.0008, 0.0008, 0.0008], THREAD, 4)
spool = b.finish((0.15, 0, 0))

# a curved saddler's needle with a tail of thread
b = Builder("Needle")
path = [(0.0, 0, 0.0), (0.008, 0, 0.012), (0.012, 0, 0.026), (0.011, 0, 0.042), (0.008, 0, 0.055)]
b.bar(path, [0.0002, 0.0011, 0.0015, 0.0015, 0.0013], STEEL)
b.bar([(0.008, 0, 0.052), (0.02, 0.004, 0.056), (0.032, 0.002, 0.042), (0.040, -0.006, 0.03)], [0.0008] * 4, THREAD, 4)
needle = b.finish((0.25, 0, 0))

# a stitching awl: steel point, brass ferrule, a bulb of wood
b = Builder("Awl")
b.turned([(0.0002, 0.0), (0.0017, 0.018), (0.0019, 0.040)], STEEL, 6)
b.turned([(0.0055, 0.040), (0.006, 0.050)], BRASS)
b.turned([(0.0065, 0.050), (0.0115, 0.064), (0.0125, 0.080), (0.0095, 0.096), (0.004, 0.101)], WOOD)
awl = b.finish((0.35, 0, 0))

# flat-nosed pliers: two crossed arms about a brass rivet, leather-wrapped handles, jaws closed on the origin
b = Builder("Pliers")
for s in (-1, 1):
    b.bar([(s * 0.0022, 0, 0.0), (s * 0.0035, 0, 0.018), (s * 0.002, 0, 0.034), (-s * 0.006, 0, 0.048)], [0.0016, 0.0027, 0.0034, 0.0032], STEEL)
    b.bar([(-s * 0.006, 0, 0.047), (-s * 0.014, 0, 0.075), (-s * 0.016, 0, 0.095)], [0.003, 0.0027, 0.0025], STEEL)
    b.bar([(-s * 0.013, 0, 0.070), (-s * 0.016, 0, 0.095), (-s * 0.0145, 0, 0.122)], [0.0042, 0.0046, 0.0035], LEATHER)
b.bar([(0, -0.0048, 0.037), (0, 0.0048, 0.037)], [0.0036, 0.0036], BRASS, 8)
pliers = b.finish((0.45, 0, 0))

os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
for o in (tin, spool, needle, awl, pliers):
    o.location = (0, 0, 0)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "props.glb"), export_format="GLB", export_yup=True)
print("PROPS", sum(len(p.vertices) - 2 for o in (tin, spool, needle, awl, pliers) for p in o.data.polygons), "tris")
