"""Lays out tests/frontier_review.gd's pictures into sheets.   python tools/frontier/compose_review.py <folder>
<folder>/1_variants_<family>.png (restored and damaged, front and rear), 2_clues_<family>.png, 3_replacements.png.
"""
import glob, os, re, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
src = sys.argv[1]
raw = os.path.join(src, "pictures")
font = ImageFont.truetype(r"C:\Windows\Fonts\georgiab.ttf", 18)
ITEMS = open(os.path.join(ROOT, "scripts", "frontier", "frontier_items.gd"), encoding="utf-8").read()
ids = re.findall(r'^\t"((?:buckle|revolver|canteen|flask|badge)_\w+)": \{"kind": "(\w+)"', ITEMS, re.M)

def sheet(rows, cols, cw, ch, path, heads=None):
    HEAD = 30 if heads else 0
    out = Image.new("RGB", (220 + cols * cw, HEAD + len(rows) * ch), (18, 14, 12))
    d = ImageDraw.Draw(out)
    for i, h in enumerate(heads or []):
        d.text((220 + i * cw + cw / 2, HEAD / 2), h, font=font, fill=(238, 214, 160), anchor="mm")
    for r, (label, files) in enumerate(rows):
        d.multiline_text((8, HEAD + r * ch + ch / 2), label.replace("_", "\n"), font=font, fill=(238, 214, 160), anchor="lm")
        for i, f in enumerate(files):
            if f and os.path.exists(f):
                im = Image.open(f).convert("RGB")
                w, h = im.size
                im = im.crop((w * 0.14, h * 0.02, w * 0.86, h * 0.98))      # the shop's wide frame, trimmed to the piece
                im.thumbnail((cw, ch), Image.LANCZOS)
                out.paste(im, (220 + i * cw + (cw - im.width) // 2, HEAD + r * ch + (ch - im.height) // 2))
    out.save(path)
    print(os.path.basename(path))

for family in ["belt_buckle", "revolver", "canteen", "flask", "sheriff_badge"]:
    mine = [i for i, k in ids if k == family]
    rows = [(i, [os.path.join(raw, f"{i}_{s}_{v}.png") for s, v in [("restored", "front"), ("restored", "rear"), ("damaged", "front"), ("damaged", "rear")]]) for i in mine]
    sheet(rows, 4, 420, 320, os.path.join(src, f"1_variants_{family}.png"), ["Restored, front", "Restored, rear", "Damaged, front", "Damaged, rear"])
    rows = [(i, sorted(glob.glob(os.path.join(raw, f"clue_{i}_*.png")))) for i in mine]
    n = max(len(f) for _i, f in rows)
    sheet(rows, n, 330, 250, os.path.join(src, f"2_clues_{family}.png"))
tasks = sorted(glob.glob(os.path.join(raw, "fitting_*.png")))
rows = [(os.path.basename(p)[8:-4], [p, p.replace("fitting_", "fitted_")]) for p in tasks]
sheet(rows, 2, 520, 400, os.path.join(src, "3_replacements.png"), ["Being fitted", "In place"])
