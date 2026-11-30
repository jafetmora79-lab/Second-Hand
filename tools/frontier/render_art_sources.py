"""Flat (unlit) orthographic pictures of the painted Meshy models' decorated faces, the source for the artwork masks (extract_art.py).

blender -b --factory-startup -P tools/frontier/render_art_sources.py
"""
import bpy, os
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "art_src", "frontier", "meshy")
OUT = os.path.join(ROOT, "art_src", "frontier", "art")
os.makedirs(OUT, exist_ok=True)

for glb, name in [("belt_buckle_texture.glb", "src_buckle_front"), ("flask_texture.glb", "src_flask_front")]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, glb))
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = sc.render.resolution_y = 1024
    sc.render.film_transparent = True
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = 1.0                      # 1024 px = 1 model unit; the model's origin at the middle of the picture
    co = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    co.location = Vector((0, -3, 0))
    co.rotation_euler = Vector((0, 1, 0)).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    if name == "src_flask_front":                  # how far toward the viewer the surface stands at each pixel (the relief)
        import numpy as np
        from mathutils.bvhtree import BVHTree
        o = [o for o in sc.objects if o.type == "MESH"][0]
        tree = BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())
        h = np.full((1024, 1024), np.nan, np.float32)
        for row in range(340, 880):
            for col in range(80, 950):
                hit = tree.ray_cast(Vector(((col + 0.5 - 512) / 1024.0, -2.0, (512 - row - 0.5) / 1024.0)), Vector((0, 1, 0)))
                if hit[0] is not None:
                    h[row, col] = -hit[0].y
        np.save(os.path.join(OUT, name + "_height.npy"), h)
