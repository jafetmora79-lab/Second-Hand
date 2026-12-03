"""The workbench's tool mat: a tan canvas tool roll, with a stitched pocket for each of the four tools that
lie on it, and a rolled end (assets/shop/tool_mat.png, tool_mat_roll.png). Run: python tools/make_toolmat.py
The mat is 0.30 m (x, the tools' length) by 0.27 m (z) at 2.5 mm a pixel; the sleeves run along x, 0.06 m apart, as scripts/bench_tools.gd lays the tools."""
from PIL import Image, ImageDraw
import random
W, H = 120, 108
rng = random.Random(11)
base, edge, stitch = (142, 108, 66), (88, 64, 38), (66, 46, 26)
sleeve, sleeve_lip = (156, 120, 76), (184, 148, 98)
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()
R = 7
def inside(x, y):                                           # a rounded rectangle
    cx = min(max(x, R), W - 1 - R)
    cy = min(max(y, R), H - 1 - R)
    return (x - cx) ** 2 + (y - cy) ** 2 <= R * R
for y in range(H):
    for x in range(W):
        if inside(x, y):
            v = rng.choice([-5, -2, 0, 0, 2, 5]) + (3 if (x + y) % 2 else -2)
            px[x, y] = (base[0] + v, base[1] + v, base[2] + v, 255)
for y in range(H):                                          # the rolled edge, a darker band round it
    for x in range(W):
        if inside(x, y) and not (3 <= x < W - 3 and 3 <= y < H - 3 and all(inside(x + dx, y + dy) for dx in (-3, 3) for dy in (-3, 3))):
            px[x, y] = edge + (255,)
d = ImageDraw.Draw(im)
def dot(x, y):
    if 0 <= x < W and 0 <= y < H and px[x, y][3]:
        px[x, y] = stitch + (255,)
for k in range(8, W - 8, 4):                                # stitching round the edge, small and even
    dot(k, 6); dot(k + 1, 6); dot(k, H - 7); dot(k + 1, H - 7)
for k in range(8, H - 8, 4):
    dot(6, k); dot(6, k + 1); dot(W - 7, k); dot(W - 7, k + 1)
for i in range(4):                                          # a sleeve for each tool: a band the tool slides into, stitched at both sides
    cz = H / 2 + (i - 1.5) * 24
    y0, y1 = int(cz - 10), int(cz + 10)
    x0, x1 = 46, W - 10                                        # the pocket covers the tool's far half: the handle pokes out
    d.rectangle([x0, y0, x1, y1], fill=sleeve + (255,))
    d.line([x0, y0, x1, y0], fill=sleeve_lip + (255,))
    d.line([x0, y1, x1, y1], fill=edge + (255,))
    for k in range(x0, x1, 4):
        dot(k, y0 - 2); dot(k, y1 + 2)
    d.line([x0, y0, x0, y1], fill=edge + (255,))
im.save("assets/shop/tool_mat.png")
# the rolled end: bands of felt, wound round, with a darker strap
r = Image.new("RGB", (32, 16), base)
rp = r.load()
for y in range(16):
    for x in range(32):
        v = rng.choice([-2, 0, 0, 2])
        shade = -14 if y % 4 == 0 else (6 if y % 4 == 2 else 0)
        rp[x, y] = (base[0] + v + shade, base[1] + v + shade, base[2] + v + shade)
for y in range(16):
    for x in range(32):
        if x in (14, 15, 16, 17):
            rp[x, y] = (96 + (x % 2) * 4, 62, 36)   # the leather tie
r.save("assets/shop/tool_mat_roll.png")
print("tool mat written")
