"""The workbench's tool mat: a tan canvas tool roll, with a stitched pocket for each of the four tools that
lie on it, and a rolled end (assets/shop/tool_mat.png, tool_mat_roll.png). Run: python tools/make_toolmat.py
The mat is 0.30 m (x, the tools' length) by 0.27 m (z) at 2.5 mm a pixel; the sleeves run along x, 0.06 m apart, as scripts/bench_tools.gd lays the tools."""
from PIL import Image, ImageDraw
import random
rng = random.Random(11)
base, edge, stitch = (142, 108, 66), (88, 64, 38), (66, 46, 26)
sleeve, sleeve_lip = (156, 120, 76), (184, 148, 98)
def make(name, W, H, n, pitch, mouth):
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
    pocket, pocket_hi, shadow = (168, 130, 84), (196, 160, 108), (58, 40, 22)
    x0, x1 = mouth, W - 8                                          # the pockets: the mouth faces the handles, which poke out beyond it
    for i in range(n):
        cz = H / 2 + (i - (n - 1) / 2) * pitch
        y0, y1 = int(cz - pitch / 2 + 1), int(cz + pitch / 2 - 1)
        d.rectangle([x0, y0, x1, y1], fill=pocket + (255,))
        for k in range(y0, y1 + 1):                             # a little shading across the pocket, darker at the sides
            edge_d = min(k - y0, y1 - k)
            if edge_d < 3:
                d.line([x0, k, x1, k], fill=(pocket[0] - 26 + edge_d * 8, pocket[1] - 26 + edge_d * 8, pocket[2] - 20 + edge_d * 6, 255))
        d.rectangle([x0 - 7, y0 + 1, x0 - 1, y1 - 1], fill=shadow + (255,))      # the dark mouth: the tool goes in here
        d.line([x0, y0, x0, y1], fill=pocket_hi + (255,), width=2)               # the lip, lit
        d.line([x0 - 1, y0, x0 - 1, y1], fill=edge + (255,))
        d.line([x0, y0, x1, y0], fill=edge + (255,)); d.line([x0, y1, x1, y1], fill=edge + (255,))
        for k in range(x0 + 3, x1, 4):                          # stitched along both sides of the pocket
            dot(k, y0 + 3); dot(k, y1 - 3)
        d.line([x1, y0, x1, y1], fill=edge + (255,))
        for k in range(y0 + 2, y1, 3):
            dot(x0 + 3, k)                                      # and across the mouth
    im = im.transpose(Image.FLIP_LEFT_RIGHT)                   # the pockets open at the far end, away from you, the tools' working ends poking out
    im.save("assets/shop/%s.png" % name)

for n in range(1, 5):                                       # a roll for however many of its tools have arrived
    make("tool_mat_%d" % n, 120, 24 * n + 12, n, 24, 20)
for n in range(1, 6):
    make("tool_mat2_%d" % n, 104, 18 * n + 12, n, 18, 20)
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
