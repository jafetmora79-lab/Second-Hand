"""Joins build/caps/*.png into build/cap_sheet.png: a row per flask/canteen variation, three states."""
import os
from PIL import Image, ImageDraw
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ids = ["canteen_military_surplus", "canteen_ranchers", "canteen_mountain_expedition", "canteen_copper_traveler", "canteen_tourist_reproduction",
       "flask_longhorn_leather", "flask_silver_gentleman", "flask_mountain_hunter", "flask_copper_traveler", "flask_tourist_replica"]
w, h = 280, 210
sheet = Image.new("RGB", (w * 3, h * len(ids)))
for r, i in enumerate(ids):
    for c, st in enumerate(["damaged", "original", "spare"]):
        im = Image.open("build/caps/%s_%s.png" % (i, st)).convert("RGB").resize((w, h))
        ImageDraw.Draw(im).text((6, 5), "%s  %s" % (i, st), fill=(255, 255, 255))
        sheet.paste(im, (c * w, r * h))
sheet.save("build/cap_sheet.png")
