"""Joins build/revolvers/<mode>_*.png into build/revolver_sheet_<mode><suffix>.png: one row per variation, columns side / close / other.
    python tools/sheet_revolvers.py neutral|shop [suffix]"""
import os, sys
from PIL import Image, ImageDraw
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
mode = sys.argv[1] if len(sys.argv) > 1 else "neutral"
ids = ["revolver_frontier_standard", "revolver_silver_presentation", "revolver_ranchers_companion", "revolver_collectors_edition", "revolver_western_replica"]
cols = ["side", "close", "other"]
w, h = 480, 330
sheet = Image.new("RGB", (w * len(cols), h * len(ids)))
for r, i in enumerate(ids):
    for c, a in enumerate(cols):
        im = Image.open("build/revolvers/%s_%s_%s.png" % (mode, i, a)).convert("RGB").resize((w, h), Image.LANCZOS)
        ImageDraw.Draw(im).text((8, 6), "%s  (%s, %s light)" % (i[9:], a, mode), fill=(255, 255, 255))
        sheet.paste(im, (c * w, r * h))
sheet.save("build/revolver_sheet_%s%s.png" % (mode, sys.argv[2] if len(sys.argv) > 2 else ""))
