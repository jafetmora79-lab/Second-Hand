"""Lays out tests/frontier_sheet.gd's renders: docs/frontier/<kind>_comparison.png.   python tools/frontier/compose_sheet.py"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
import re, sys
SKINS = open(os.path.join(ROOT, "scripts", "frontier", "frontier_skins.gd"), encoding="utf-8").read()
KINDS = ["belt_buckle", "revolver", "canteen", "flask", "sheriff_badge"]
VIEWS = ["face", "mat", "back", "under"]

def variants(kind):
    block = SKINS[SKINS.index('\t"%s": {' % kind):]
    return re.findall(r'^\t\t"(\w+)": \{', block[:block.index("\n\t},")], re.M)

CW, CH, HEAD = 480, 390, 44

font = ImageFont.truetype(r"C:\Windows\Fonts\georgiab.ttf", 22)
os.makedirs(os.path.join(ROOT, "docs", "frontier"), exist_ok=True)
for kind in sys.argv[1:] or KINDS:
    names = [("meshy_original", "Meshy original (benchmark)")] + [(v, "%d. %s" % (i + 1, v.replace("_", " ").title())) for i, v in enumerate(variants(kind))]
    for view in VIEWS:
        paths = [os.path.join(ROOT, "tools", "shots", f"frontier_{kind}_{n}_{view}.png") for n, _l in names]
        if not all(os.path.exists(p) for p in paths):
            continue
        sheet = Image.new("RGB", (CW * 3, (CH + HEAD) * 2), (18, 14, 12))
        d = ImageDraw.Draw(sheet)
        for i, (name, label) in enumerate(names):
            x, y = (i % 3) * CW, (i // 3) * (CH + HEAD)
            sheet.paste(Image.open(paths[i]).convert("RGB").resize((CW, CH), Image.LANCZOS), (x, y + HEAD))
            d.text((x + CW / 2, y + HEAD / 2), label, font=font, fill=(238, 214, 160), anchor="mm")
        out = os.path.join(ROOT, "docs", "frontier", f"{kind}_{view}.png")
        sheet.save(out, optimize=True)
        print(os.path.basename(out))
