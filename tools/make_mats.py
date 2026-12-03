"""The two mats, as things with a body: the workbench's muted charcoal-green felt and the counter's padded burgundy velvet.
Blender makes their shape (rounded corners, a rolled edge, a slight pad), this script's second half paints their pixel textures
(weave, stitching, a little wear). Run both from the project folder:
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/make_mats.py     (assets/shop/mat_*.glb)
  python tools/make_mats.py                                                                   (assets/shop/mat_*.png)
Sizes are the ones scripts/shop.gd uses; each mat's underside is at 0, its face at its thickness."""
import math, sys

#          width (x), depth (z), thickness, pad (the middle's rise), corner radius
MATS = {"bench": (0.46, 0.43, 0.0046, 0.0000, 0.028), "counter": (0.47, 0.23, 0.0100, 0.0010, 0.030)}


def outline(w, d, r, grow=0.0):
    """A rounded rectangle's points, going round, grown outward by `grow` (negative: inward)."""
    pts = []
    hw, hd, r2 = w / 2 + grow, d / 2 + grow, max(0.004, r + grow)
    for cx, cy, a0 in ((hw - r2, hd - r2, 0), (-hw + r2, hd - r2, 90), (-hw + r2, -hd + r2, 180), (hw - r2, -hd + r2, 270)):
        for k in range(6):
            a = math.radians(a0 + k * 18)
            pts.append((cx + math.cos(a) * r2, cy + math.sin(a) * r2))
    return pts


def blender():
    import bpy, bmesh
    for name, (w, d, h, pad, r) in MATS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UVMap")
        # rings from the underside up over a rolled edge to the face: (grow, height)
        rings = [(-0.0015, 0.0), (0.0, h * 0.28), (0.0, h * 0.62), (-0.002, h * 0.9), (-0.005, h), (-0.03, h + pad)]
        verts = [[bm.verts.new((x, y, z)) for x, y in outline(w, d, r, g)] for g, z in rings]
        n = len(verts[0])
        faces = [[a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]] for a, b in zip(verts, verts[1:]) for i in range(n)]
        faces.append(verts[-1])
        faces.append(list(reversed(verts[0])))
        for f in faces:
            face = bm.faces.new(f)
            face.smooth = False
            for loop in face.loops:                       # laid flat from above: the texture is the mat seen from over it
                loop[uv].uv = (loop.vert.co.x / w + 0.5, loop.vert.co.y / d + 0.5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new("Mat")
        bm.to_mesh(mesh)
        bm.free()
        ob = bpy.data.objects.new("Mat", mesh)
        bpy.context.scene.collection.objects.link(ob)
        bpy.ops.export_scene.gltf(filepath="assets/shop/mat_%s.glb" % name, export_format="GLB", export_materials="NONE", export_yup=True)
        print("mat", name, len(mesh.polygons), "faces")


def paint():
    from PIL import Image, ImageDraw
    import random
    looks = {  # felt, its flecks, the border, the stitches
        "bench": ((44, 56, 50), [(40, 51, 46), (48, 61, 54), (45, 58, 51), (42, 54, 48)], (30, 37, 34), (96, 108, 100)),     # muted charcoal-green felt, a quiet edge
        "counter": ((56, 9, 22), [(46, 6, 17), (66, 13, 27), (60, 10, 25), (50, 7, 19)], (36, 5, 13), (176, 136, 62)),
    }
    for name, (base, flecks, edge, stitch) in looks.items():
        w, d = MATS[name][0], MATS[name][1]
        W, H = int(w * 420), int(d * 420)
        rng = random.Random(1956)
        im = Image.new("RGB", (W, H), base)
        px = im.load()
        for y in range(H):
            for x in range(W):
                if rng.random() < 0.55:
                    px[x, y] = rng.choice(flecks)
                if name == "counter" and (x + y * 2) % 11 == 0:      # the nap of velvet catching the light in slants
                    r, g, b = px[x, y]; px[x, y] = (r + 8, g + 3, b + 4)
        dr = ImageDraw.Draw(im)
        for _ in range(5 if name == "bench" else 10):              # wear: rubbed patches, a few scratches and a mark or two
            x, y = rng.randrange(14, W - 20), rng.randrange(14, H - 14)
            if name == "bench" and rng.random() < 0.5:
                dr.line([(x, y), (x + rng.randrange(4, 12), y + rng.randrange(-3, 4))], fill=(50, 63, 56))
            else:
                for _k in range(18):
                    qx, qy = x + int(rng.gauss(0, 5)), y + int(rng.gauss(0, 3))
                    if 0 <= qx < W and 0 <= qy < H:
                        r, g, b = px[qx, qy]; px[qx, qy] = (min(255, r + 12), min(255, g + 10), min(255, b + 8))
        band = 4 if name == "bench" else 5
        dr.rectangle([0, 0, W - 1, H - 1], outline=edge, width=band)  # leather binding / folded velvet
        inset = band + 4
        step = 6 if name == "bench" else 8                        # the bench's stitching: small and even
        for x in range(inset, W - inset - 3, step):
            for y in (inset, H - inset - 1):
                dr.line([(x, y), (x + 4, y)], fill=stitch)
        for y in range(inset, H - inset - 3, step):
            for x in (inset, W - inset - 1):
                dr.line([(x, y), (x, y + 4)], fill=stitch)
        im.save("assets/shop/mat_%s.png" % name)
        print("mat_%s.png" % name, W, H)


if "bpy" in sys.modules or any(a.endswith("blender.exe") or a == "-b" for a in sys.argv):
    blender()
else:
    paint()
