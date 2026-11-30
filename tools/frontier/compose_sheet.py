"""Lays out tests/frontier_sheet.gd's renders: docs/frontier/<kind>_comparison.png.   python tools/frontier/compose_sheet.py"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
KIND = "belt_buckle"
NAMES = [("meshy_original", "Meshy original (benchmark)"), ("silver_eagle", "1. Silver Eagle (eagle art needed)"),
         ("brass_longhorn", "2. Brass Longhorn"), ("rodeo_champion", "3. Rodeo Champion"),
         ("copper_horseshoe", "4. Copper Horseshoe"), ("tourist_replica", "5. Tourist Replica")]
VIEWS = [("face", "Face"), ("mat", "As it lies on the mat"), ("back", "Back")]
CW, CH, HEAD = 480, 390, 44

font = ImageFont.truetype(r"C:\Windows\Fonts\georgiab.ttf", 22)
os.makedirs(os.path.join(ROOT, "docs", "frontier"), exist_ok=True)
for view, title in VIEWS:
    sheet = Image.new("RGB", (CW * 3, (CH + HEAD) * 2), (18, 14, 12))
    d = ImageDraw.Draw(sheet)
    for i, (name, label) in enumerate(NAMES):
        x, y = (i % 3) * CW, (i // 3) * (CH + HEAD)
        im = Image.open(os.path.join(ROOT, "tools", "shots", f"frontier_{KIND}_{name}_{view}.png")).convert("RGB")
        sheet.paste(im.resize((CW, CH), Image.LANCZOS), (x, y + HEAD))
        d.text((x + CW / 2, y + HEAD / 2), label, font=font, fill=(238, 214, 160), anchor="mm")
    out = os.path.join(ROOT, "docs", "frontier", f"{KIND}_{view}.png")
    sheet.save(out, optimize=True)
    print(out)
