"""The music box's front island (top left of its atlas) was baked 2 degrees crooked by Meshy: the inlay frame leans against the box's
edges. This straightens that one island and writes assets/items/music_box_atlas.png, which Models.build swaps in. Nothing else changes.
Run: python tools/straighten_music_box.py"""
import numpy as np
from PIL import Image

SRC = "assets/items/music_box_parts_Image_0.png"
DST = "assets/items/music_box_atlas.png"
BOX = (4, 4, 588, 220)          # the island: left, top, right, bottom
H = (1.0, -0.029)               # how the frame's horizontal edges lean in the baked picture (measured -0.037, tuned until the output's are level)
V = (0.079, 1.0)                # ...and its vertical ones (measured dx/dy 0.07 left, 0.056 right; tuned until upright)
PAD = 40

im = Image.open(SRC).convert("RGBA")
a = np.array(im)
l, t, r, b = BOX
isl = a[t:b, l:r]
padded = np.pad(isl, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
w, h = padded.shape[1], padded.shape[0]
cx, cy = w / 2.0, h / 2.0
# source = centre + M * (output - centre), M's columns are the leaning edges
ma, mb, mc, md = H[0], V[0], H[1], V[1]
coef = (ma, mb, cx - ma * cx - mb * cy, mc, md, cy - mc * cx - md * cy)
out = Image.fromarray(padded).transform((w, h), Image.AFFINE, coef, resample=Image.BICUBIC)
out = np.array(out)[PAD:PAD + (b - t), PAD:PAD + (r - l)]
a[t:b, l:r] = out
Image.fromarray(a).save(DST)
print("wrote", DST)
