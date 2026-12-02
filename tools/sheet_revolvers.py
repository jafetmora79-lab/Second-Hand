"""Joins build/revolvers/*.png into build/revolver_sheet.png: one row per variation, top and front angle."""
import os, sys
from PIL import Image, ImageDraw
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ids = ["revolver_frontier_standard", "revolver_silver_presentation", "revolver_ranchers_companion", "revolver_collectors_edition", "revolver_western_replica"]
w, h = 480, 330
sheet = Image.new("RGB", (w * 2, h * len(ids)))
for r, i in enumerate(ids):
    for c, a in enumerate(["front", "close"]):
        im = Image.open("build/revolvers/%s_%s.png" % (i, a)).convert("RGB").resize((w, h))
        ImageDraw.Draw(im).text((8, 6), "%s  (%s)" % (i[9:], a), fill=(255, 255, 255))
        sheet.paste(im, (c * w, r * h))
sheet.save("build/revolver_sheet%s.png" % (sys.argv[1] if len(sys.argv) > 1 else ""))
