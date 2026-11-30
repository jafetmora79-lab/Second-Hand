"""Makes a supplied artwork on a white background into the pipeline's format: art_src/frontier/art/<name>.png, grey = shading,
alpha = shape, cropped, 1024 px wide at most. Background is the near-white reaching in from the border, and any sizeable
pure-white pocket enclosed by the drawing.
    python tools/frontier/cut_art.py <picture> <name>
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, name = sys.argv[1], sys.argv[2]
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art_src", "frontier", "art")
im = Image.open(src).convert("RGBA")
a = np.asarray(Image.alpha_composite(Image.new("RGBA", im.size, (255, 255, 255, 255)), im).convert("L"), np.float32) / 255.0
lab, n = ndimage.label(a > 0.9)
edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
index = range(1, n + 1)
size = ndimage.sum(np.ones_like(a), lab, index)
mean = ndimage.mean(a, lab, index)
back = [i for i in index if i in edge or (size[i - 1] > 150 and mean[i - 1] > 0.98)]
shape = ~np.isin(lab, back)
shape = ndimage.binary_opening(shape, iterations=1)
lab, n = ndimage.label(shape)
size = ndimage.sum(shape, lab, range(1, n + 1))
shape = np.isin(lab, 1 + np.nonzero(size > 400)[0])                ## stray specks of the paper
ys, xs = np.nonzero(shape)
crop = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
g = (a[crop] * 255).astype(np.uint8)
out = Image.fromarray(np.dstack([g, g, g, (shape[crop] * 255).astype(np.uint8)]), "RGBA")
if out.width > 1024:
    out = out.resize((1024, round(out.height * 1024 / out.width)), Image.LANCZOS)
out.save(os.path.join(ART, name + ".png"), optimize=True)
print(name, out.size)
