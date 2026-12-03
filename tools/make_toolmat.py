"""The workbench's tool mat: dark stitched leather with a lane for each of the four tools that lie on it (assets/shop/tool_mat.png).
Run: python tools/make_toolmat.py   (0.27 m square at 2.5 mm a pixel; lanes run along x, 0.06 m apart, as scripts/bench_tools.gd lays the tools)"""
from PIL import Image, ImageDraw
import random
N = 108
rng = random.Random(7)
base, edge, stitch = (58, 46, 38), (38, 29, 24), (156, 126, 90)
lane, lane_edge = (46, 36, 30), (84, 66, 52)
im = Image.new("RGB", (N, N), base)
px = im.load()
for y in range(N):
    for x in range(N):
        v = rng.choice([-3, -1, 0, 1, 3])
        r, g, b = base
        px[x, y] = (r + v, g + v, b + v)
d = ImageDraw.Draw(im)
d.rectangle([0, 0, N - 1, N - 1], outline=edge, width=3)             # the rolled edge
for k in range(5, N - 5, 4):                                         # stitching round it, small and even
    for (x, y) in ((k, 6), (k, N - 7), (6, k), (N - 7, k)):
        px[x, y] = stitch
        px[min(x + 1, N - 1) if y in (6, N - 7) else x, y if y in (6, N - 7) else min(y + 1, N - 1)] = stitch
for i in range(4):                                                   # a lane for each tool, a little sunk, with a lighter lip
    cz = N / 2 + (i - 1.5) * 24
    x0, x1, y0, y1 = 12, N - 12, int(cz - 10), int(cz + 10)
    d.rectangle([x0, y0, x1, y1], fill=lane, outline=lane_edge)
    d.line([x0 + 1, y1, x1, y1], fill=edge)
im.save("assets/shop/tool_mat.png")
print("tool_mat.png written")
