"""Cuts the decorations out of the flat pictures of the painted Meshy models (render_art_sources.py), as reusable artwork:
art_src/frontier/art/<name>.png, RGBA, alpha = the shape, grey = the painter's own shading inside it (mid grey = average).
Any of these can be replaced by hand-made or generated art of the same name (see docs/frontier/ART_REQUESTS.md).
    python tools/frontier/extract_art.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art_src", "frontier", "art")

def load(name):
    im = np.asarray(Image.open(os.path.join(ART, name)).convert("RGB"), dtype=np.float32) / 255.0
    return im @ np.array([0.299, 0.587, 0.114], dtype=np.float32)

def save(name, lum, mask):
    ys, xs = np.nonzero(mask)
    y0, y1, x0, x1 = ys.min() - 2, ys.max() + 3, xs.min() - 2, xs.max() + 3
    m = mask[y0:y1, x0:x1]
    l = lum[y0:y1, x0:x1]
    shade = np.clip(0.5 + (l - l[m].mean()) * 1.4, 0, 1)
    soft = ndimage.gaussian_filter(m.astype(np.float32), 0.6)
    rgba = np.dstack([shade * 255, shade * 255, shade * 255, soft * 255]).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(os.path.join(ART, name + ".png"))
    print(name, x1 - x0, y1 - y0)

def clean(m, smallest):
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    m = np.isin(lab, 1 + np.nonzero(sizes >= smallest)[0])
    holes = ndimage.binary_fill_holes(m) & ~m                       ## specks of the ground inside a dark shape
    lab, n = ndimage.label(holes)
    sizes = ndimage.sum(holes, lab, range(1, n + 1))
    return m | np.isin(lab, 1 + np.nonzero(sizes < 60)[0])

def pieces(m, smallest=400, edge=True):
    """The big pieces of m; with `edge` False, only those not cut off by the box's border (strays reaching in from a neighbour)."""
    lab, n = ndimage.label(m)
    ys, xs = np.nonzero(m)
    out = np.zeros_like(m)
    for i, sl in enumerate(ndimage.find_objects(lab)):
        part = lab[sl] == i + 1
        cut = sl[0].start <= ys.min() or sl[0].stop >= ys.max() + 1 or sl[1].start <= xs.min() or sl[1].stop >= xs.max() + 1
        if part.sum() >= smallest and (edge or not cut or part.sum() > 3000):
            out[sl] |= part
    return out

def box(m, x0, y0, x1, y1):
    out = np.zeros_like(m)
    out[y0:y1, x0:x1] = m[y0:y1, x0:x1]
    return out

# ---- the buckle: dark engraving on a pale mottled ground ----
lum = load("src_buckle_front.png")
soft = ndimage.gaussian_filter(lum, 1.6)
ground = ndimage.percentile_filter(soft[::4, ::4], 82, size=26)
ground = ndimage.zoom(ground, 4, order=1)
dark = soft < ground * 0.68
yy, xx = np.mgrid[0:1024, 0:1024]
inside = ((xx - 478) / 395.0) ** 2 + ((yy - 513) / 292.0) ** 2 < 1.0     ## inside the rim's groove
dark = clean(dark & inside, 220)

save("star", lum, pieces(box(dark, 424, 224, 560, 344), 2000))
save("scroll_top", lum, pieces(box(dark, 140, 255, 420, 385), 700))
save("scroll_bottom", lum, pieces(box(dark, 150, 628, 416, 768), 700, False))
save("scene_mountain_horse", lum, pieces(box(dark, 88, 346, 872, 625), 500, False))
save("horse", lum, pieces(box(dark, 334, 452, 572, 612) & ~box(dark, 334, 600, 572, 612), 2000))
save("mountains", lum, pieces(box(dark, 228, 346, 752, 497) & ~box(dark, 330, 452, 575, 497), 900))
save("pines", lum, pieces(box(dark, 92, 398, 305, 592) & ~box(dark, 215, 398, 305, 462), 900))   ## without the scroll tip above them

def rect(x0, y0, x1, y1):
    r = np.zeros((1024, 1024), bool)
    r[y0:y1, x0:x1] = True
    return r

# ---- the flask: a pale relief on dark leather ----
lum = load("src_flask_front.png")
h = np.load(os.path.join(ART, "src_flask_front_height.npy"))
base = np.nanpercentile(h[360:860], 8, axis=0)                  ## the leather itself, column by column (it curves side to side)
rise = np.nan_to_num(h - base[None, :], nan=0.0)
pale = (rise > 0.005) & rect(180, 372, 850, 850)
pale = ndimage.binary_closing(pale, iterations=2)
lab, n = ndimage.label(pale)
sizes = ndimage.sum(pale, lab, range(1, n + 1))
objs = ndimage.find_objects(lab)
cms = ndimage.center_of_mass(pale, lab, range(1, n + 1))
## horns and skull: big enough, in the upper part or on the middle line; the flourish: what is left on the lower left
skull = [i + 1 for i in range(n) if sizes[i] > 400 and (cms[i][0] < 520 or 450 < cms[i][1] < 580) and cms[i][0] < 735]
save("longhorn", lum, np.isin(lab, skull))
left = [i + 1 for i in range(n) if sizes[i] > 300 and cms[i][0] > 540 and cms[i][1] < 440]
save("flourish", lum, np.isin(lab, left))                        ## the left one (mirror it for the right)
