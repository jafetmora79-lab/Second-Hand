"""Before and after restoration, rendered in Blender from the editable .blend files.

    python tools/frontier/render_restoration.py            (composes the "as it arrives" textures, then runs Blender)

"Before": every cosmetic layer, a film of grime and every fault the kind can carry (the same transforms the game applies:
scripts/frontier/frontier_bench.gd). "After": the variant as made. docs/frontier/blender_before_after.png.
"""
import math, os, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TMP = os.path.join(ROOT, "tools", "shots", "blender")
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
SHOW = {"belt_buckle": "silver_eagle", "revolver": "ranchers_companion", "canteen": "ranchers_canteen", "flask": "longhorn_leather",
        "sheriff_badge": "county_sheriff"}
LAYERS = {"belt_buckle": [], "revolver": ["grip", "engraving", "polish"], "canteen": ["covering", "decor"],
          "flask": ["leather", "decor", "polish", "stitch"], "sheriff_badge": ["engraving", "polish"]}
VIEWS = {"belt_buckle": ["top", "bottom"], "revolver": ["top"], "canteen": ["front", "left"], "flask": ["front"], "sheriff_badge": ["top", "bottom"]}

def compose():
    import numpy as np
    from PIL import Image
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import frontier_textures as ft
    from buckle_textures import noise, blocks
    os.makedirs(TMP, exist_ok=True)
    def over(base, path):
        top = Image.open(path).convert("RGBA").resize(base.size, Image.NEAREST)
        return Image.alpha_composite(base.convert("RGBA"), top)
    def film(im, n):
        a = np.asarray(im.convert("RGB"), np.float32)
        k = (0.22 + 0.4 * n)[..., None]
        return Image.fromarray((a * (1 - k) + np.array([62, 42, 22], np.float32) * k).astype(np.uint8))
    for kind, variant in SHOW.items():
        d = os.path.join(ROOT, "assets", "frontier", kind)
        if kind == "belt_buckle":
            rng = np.random.default_rng(5)
            for surface, layers in [("face", ["engraving", "polish_face"]), ("body", ["polish_body"]), ("back", [])]:
                im = Image.open(os.path.join(d, f"{variant}_{surface}.png"))
                for name in layers:
                    im = over(im, os.path.join(d, f"layer_{name}.png"))
                n = noise(im.width, im.height, 24, rng) * 0.6 + blocks(im.width, im.height, 6, rng) * 0.4
                film(im, n).save(os.path.join(TMP, f"{kind}_{surface}.png"))
        else:
            k = ft.Skin(kind)
            im = Image.open(os.path.join(d, variant + ".png"))
            for name in LAYERS[kind]:
                im = over(im, os.path.join(d, f"layer_{name}.png"))
            n = ft.smooth3(k.P, 0.08, 7) * 0.6 + ft.blocks3(k.P, 0.014, 8) * 0.4
            film(im, n).save(os.path.join(TMP, f"{kind}.png"))
        print("composed", kind)

def render():
    import bpy, bmesh
    from mathutils import Vector, Matrix
    labels = []
    for kind, variant in SHOW.items():
        for stage in ["before", "after"]:
            bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT, "art_src", "frontier", "blend", kind + ".blend"))
            sc = bpy.context.scene
            d = os.path.join(ROOT, "assets", "frontier", kind)
            def paint(mat, path):
                mat.use_nodes = True
                nodes = mat.node_tree.nodes
                tex = nodes.new("ShaderNodeTexImage")
                tex.image = bpy.data.images.load(path)
                tex.interpolation = "Closest"
                nodes.active = tex
                mat.node_tree.links.new(tex.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
            for mat in list(bpy.data.materials):
                if kind == "belt_buckle":
                    surface = {"Body": "body", "Bezel": "body", "Face": "face", "Back": "back"}.get(mat.name)
                    if surface:
                        paint(mat, os.path.join(TMP, f"{kind}_{surface}.png") if stage == "before" else os.path.join(d, f"{variant}_{surface}.png"))
                    elif mat.name == "Turquoise":
                        paint(mat, os.path.join(d, "turquoise.png"))
                    elif mat.name == "Socket":
                        dark = os.path.join(TMP, "socket.png")
                        img = bpy.data.images.new("socket", 4, 4)
                        img.pixels = [0.09, 0.07, 0.05, 1.0] * 16
                        img.filepath_raw, img.file_format = dark, "PNG"
                        img.save()
                        paint(mat, dark)
                elif mat.name in ("Body", "Pin"):
                    paint(mat, os.path.join(TMP, kind + ".png") if stage == "before" else os.path.join(d, variant + ".png"))
            ob = bpy.data.objects
            if "StrapTorn" in ob:
                ob["StrapTorn"].hide_render = stage != "before"
            if stage == "before":
                def about(o, pivot, m):
                    o.data.transform(Matrix.Translation(pivot) @ m @ Matrix.Translation(-pivot))
                def bounds(o):
                    co = [v.co for v in o.data.vertices]
                    lo = Vector([min(c[i] for c in co) for i in range(3)])
                    hi = Vector([max(c[i] for c in co) for i in range(3)])
                    return lo, hi, (lo + hi) / 2
                if "Cap" in ob:
                    lo, hi, c = bounds(ob["Cap"])
                    about(ob["Cap"], Vector((c.x, c.y, lo.z)), Matrix.Rotation(0.2, 4, (0, -1, 0)) @ Matrix.Diagonal((1.06, 0.94, 0.8, 1)))
                if "Stud" in ob:
                    lo, hi, c = bounds(ob["Stud"])
                    about(ob["Stud"], Vector((c.x, c.y, hi.z)), Matrix.Rotation(0.62, 4, (0, -1, 0)))
                if "Gem1" in ob:
                    ob["Gem1"].hide_render = True
                if "PinBar" in ob:
                    lo, hi, c = bounds(ob["PinBar"])
                    about(ob["PinBar"], Vector((lo.x, c.y, c.z)), Matrix.Rotation(0.42, 4, "Z"))
                if "StrapTorn" in ob:
                    ob["Strap"].hide_render = True
                elif "Strap" in ob:
                    bm = bmesh.new()
                    bm.from_mesh(ob["Strap"].data)
                    gone = []
                    for f in bm.faces:
                        m = f.calc_center_median()
                        ragged = math.sin(-m.y * 180) * 0.012
                        if m.x < -0.33 and -0.2 + ragged < m.z < -0.075 + ragged:
                            gone.append(f)
                    bmesh.ops.delete(bm, geom=gone, context="FACES")
                    bm.to_mesh(ob["Strap"].data)
                    bm.free()
                if kind == "sheriff_badge":
                    turn = Matrix.Rotation(0.5, 4, "X")
                    pivot = Vector((0, 0.27, 0))
                    for o in sc.objects:
                        if o.type == "MESH":
                            for v in o.data.vertices:
                                if v.co.y > 0.27 and abs(v.co.x) < 0.17:
                                    v.co = pivot + turn @ (v.co - pivot)
            sc.render.engine = "BLENDER_WORKBENCH"
            sc.render.resolution_x, sc.render.resolution_y = 560, 460
            sc.render.film_transparent = False
            sh = sc.display.shading
            sh.light = "STUDIO"
            sh.color_type = "TEXTURE"
            sh.background_type = "VIEWPORT"
            sh.background_color = (0.007, 0.0045, 0.0035)
            sc.view_settings.view_transform = "Standard"
            sc.view_settings.exposure = 1.1
            sc.display.render_aa = "8"
            meshes = [o for o in sc.objects if o.type == "MESH"]
            pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
            lo = Vector([min(p[i] for p in pts) for i in range(3)])
            hi = Vector([max(p[i] for p in pts) for i in range(3)])
            centre = (lo + hi) / 2
            cam = bpy.data.cameras.new("c")
            cam.type = "ORTHO"
            cam.ortho_scale = max(hi - lo) * (1.18 if kind in ("belt_buckle", "revolver", "sheriff_badge") else 1.42)
            co = bpy.data.objects.new("c", cam)
            sc.collection.objects.link(co)
            sc.camera = co
            for view in VIEWS[kind]:
                direction = Vector({"top": (0.12, -0.3, 1), "bottom": (0.12, -0.3, -1), "front": (0.22, -1, 0.2), "left": (-0.9, -0.55, 0.12)}[view]).normalized()
                co.location = centre + direction * 4
                co.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
                sc.render.filepath = os.path.join(TMP, f"r_{kind}_{view}_{stage}.png")
                bpy.ops.render.render(write_still=True)

def sheet():
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype(r"C:\Windows\Fonts\georgiab.ttf", 22)
    rows = [(k, v) for k in SHOW for v in VIEWS[k]]
    CW, CH, HEAD = 560, 460, 40
    out = Image.new("RGB", (CW * 2, HEAD + CH * len(rows)), (18, 14, 12))
    d = ImageDraw.Draw(out)
    for i, label in enumerate(["Before", "After"]):
        d.text((i * CW + CW / 2, HEAD / 2), label, font=font, fill=(238, 214, 160), anchor="mm")
    for r, (kind, view) in enumerate(rows):
        for i, stage in enumerate(["before", "after"]):
            out.paste(Image.open(os.path.join(TMP, f"r_{kind}_{view}_{stage}.png")).convert("RGB"), (i * CW, HEAD + r * CH))
    out.save(os.path.join(ROOT, "docs", "frontier", "blender_before_after.png"), optimize=True)
    print("sheet")

if "--render" in sys.argv:
    render()
else:
    compose()
    r = subprocess.run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", os.path.abspath(__file__), "--", "--render"],
                       capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if r.returncode != 0:
        print(r.stdout[-3000:], r.stderr[-3000:])
        sys.exit(1)
    sheet()
