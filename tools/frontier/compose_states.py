"""Lays out tests/frontier_states.gd's pictures.   python tools/frontier/compose_states.py <folder with the shots>
docs/frontier/restoration_states.png (before, partly, restored) and docs/frontier/restoration_bench.png (tasks under way)."""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SHOTS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "tools", "shots")
font = ImageFont.truetype(r"C:\Windows\Fonts\georgiab.ttf", 22)
rows = [("belt_buckle", "top"), ("belt_buckle", "bottom"), ("revolver", "top"), ("canteen", "front"), ("canteen", "left"),
        ("flask", "front"), ("sheriff_badge", "top"), ("sheriff_badge", "bottom")]
stages = [("before", "As it arrives"), ("partly", "Cleaning and repair kits"), ("restored", "Fully restored")]
CW, CH, HEAD = 420, 341, 40
sheet = Image.new("RGB", (CW * 3, HEAD + CH * len(rows)), (18, 14, 12))
d = ImageDraw.Draw(sheet)
for i, (_s, label) in enumerate(stages):
    d.text((i * CW + CW / 2, HEAD / 2), label, font=font, fill=(238, 214, 160), anchor="mm")
for r, (kind, side) in enumerate(rows):
    for i, (stage, _l) in enumerate(stages):
        im = Image.open(os.path.join(SHOTS, f"state_{kind}_{side}_{stage}.png")).convert("RGB").resize((CW, CH), Image.LANCZOS)
        sheet.paste(im, (i * CW, HEAD + r * CH))
os.makedirs(os.path.join(ROOT, "docs", "frontier"), exist_ok=True)
sheet.save(os.path.join(ROOT, "docs", "frontier", "restoration_states.png"), optimize=True)

bench = sorted(glob.glob(os.path.join(SHOTS, "bench_*.png")))
CW, CH = 480, 390
sheet = Image.new("RGB", (CW * 3, (CH + 30) * ((len(bench) + 2) // 3)), (18, 14, 12))
d = ImageDraw.Draw(sheet)
for i, p in enumerate(bench):
    x, y = i % 3 * CW, i // 3 * (CH + 30)
    sheet.paste(Image.open(p).convert("RGB").resize((CW, CH), Image.LANCZOS), (x, y + 30))
    d.text((x + CW / 2, y + 15), os.path.basename(p)[6:-4], font=font, fill=(238, 214, 160), anchor="mm")
sheet.save(os.path.join(ROOT, "docs", "frontier", "restoration_bench.png"), optimize=True)
print("ok", len(bench))
