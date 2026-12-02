"""One contact sheet per scenario from the autoplayer's recording: a frame from the middle of each step, titled with the step."""
import glob, os, re, sys
from PIL import Image, ImageDraw
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
for d in sorted(glob.glob("build/play/*/")) if len(sys.argv) < 2 else ["build/play/%s/" % a for a in sys.argv[1:]]:
    kind = os.path.basename(os.path.dirname(d))
    log = os.path.join(d, "log.txt")
    if not os.path.exists(log):
        continue
    tiles = []
    for line in open(log, encoding="utf-8"):
        m = re.match(r"(.*?)\s+frames (\d+)-(\d+)", line)
        if m:
            a, b = int(m.group(2)), int(m.group(3))
            tiles.append((m.group(1), [a + (b - a) * k // 4 for k in (1, 3)]))
    if not tiles:
        continue
    W, H = 420, 236
    cols = 4
    rows = (len(tiles) * 2 + cols - 1) // cols
    img = Image.new("RGB", (W * cols, (H + 16) * rows), (20, 14, 10))
    dr = ImageDraw.Draw(img)
    i = 0
    for title, fr in tiles:
        for n in fr:
            p = os.path.join(d, "f%04d.png" % max(0, n))
            if os.path.exists(p):
                img.paste(Image.open(p).convert("RGB").resize((W, H)), ((i % cols) * W, (i // cols) * (H + 16) + 16))
            dr.text(((i % cols) * W + 4, (i // cols) * (H + 16) + 2), title[:60], fill=(255, 220, 140))
            i += 1
    img.save("build/play/sheet_%s.png" % kind)
    print("sheet", kind, len(tiles), "steps")
