"""Splits the nine letters/newspapers (art_src/documents/NN_*.png, 1152x1248 each, one shared sheet of crumpled paper with different ink on it)
into the shared paper (assets/ui/documents/paper.png) and each one's ink alone (ink_NN.png: opaque where there's ink or picture, clear
elsewhere). DocumentView puts them back together when a document is opened. The paper is the per-pixel median of the nine (every
sheet's own ink covers a small part of the page, so the median is clean paper).
    python tools/split_documents.py [threshold]"""
import glob, os, sys
import numpy as np
from PIL import Image
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
thr = float(sys.argv[1]) if len(sys.argv) > 1 else 14.0
files = sorted(glob.glob("art_src/documents/*.png"))
ims = [np.asarray(Image.open(f).convert("RGBA")).astype(np.int16) for f in files]
paper = np.median(np.stack(ims), axis=0).astype(np.int16)
Image.fromarray(paper.astype(np.uint8), "RGBA").save("assets/ui/documents/paper.png", optimize=True)
worst = 0
for f, im in zip(files, ims):
    d = np.abs(im[..., :3] - paper[..., :3]).max(axis=2)
    ink = (d > thr) | (im[..., 3] != paper[..., 3])
    # grow by one pixel so the edge of every stroke is carried by the ink (no halo of paper-coloured error)
    g = ink.copy()
    for dy, dx in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        g |= np.roll(np.roll(ink, dy, 0), dx, 1)
    out = np.zeros_like(im)
    out[g] = im[g]
    out[g, 3] = 255
    name = os.path.basename(f).split("_")[0]
    Image.fromarray(out.astype(np.uint8), "RGBA").save("assets/ui/documents/ink_%s.png" % name, optimize=True)
    rec = np.where(g[..., None], im, paper)
    err = np.abs(rec[..., :3] - im[..., :3]).max()
    worst = max(worst, err)
    print(name, "ink px %d (%.1f%%)" % (g.sum(), 100.0 * g.mean()), "max error", err, "size", os.path.getsize("assets/ui/documents/ink_%s.png" % name))
print("paper", os.path.getsize("assets/ui/documents/paper.png"), "worst", worst)
