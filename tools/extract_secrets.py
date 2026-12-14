"""Cuts the two hidden-engraving sheets (docs/concepts/marks/secrets_1.webp, secrets_2.webp) into one mark per antique
(assets/textures/antiques/secret/<kind>.png): only the lettering is kept, so it sits in the item's own wood or metal; the paper
label is kept whole. Run: python tools/extract_secrets.py  (needs Pillow, numpy and scipy)"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# tile order, left to right, top to bottom: kind, how the lettering differs from its swatch
SHEETS = {
    "secrets_1": [("music_box", "dark"), ("pocket_watch", "dark"), ("compass", "dark"),
                  ("carved_bear", "dark"), ("lantern", "pale"), ("camera", "gold"),
                  ("snow_globe", "label"), ("toy_car", "light"), ("candlestick_phone", "dark")],
    "secrets_2": [("dog_bank", "pale"), ("duck_decoy", "dark"), ("jug", "blue"),
                  ("carriage_clock", "dark"), ("belt_buckle", "dark"), ("canteen", "dark"),
                  ("flask", "pale"), ("revolver", "pale"), ("sheriff_badge", "dark")],
}

def cut(tile, how):
    h, w = tile.shape[:2]
    rgb = tile[..., :3]
    lum = rgb @ np.array([0.3, 0.59, 0.11])
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = rgb
    if how == "label":                                   # the torn paper itself, without the black round it
        out[..., 3] = ndimage.binary_fill_holes(lum > 60) * 255.0
        return out
    inside = np.zeros((h, w), bool)                      # clear of the swatch's rim and rivets
    inside[int(h * 0.09):int(h * 0.91), int(w * 0.035):int(w * 0.965)] = True
    base = ndimage.median_filter(lum, size=41)
    if how in ("dark", "pale"):
        a = np.clip((base - lum - 22.0) / 30.0, 0, 1)
    elif how == "light":
        a = np.clip((lum - base - 28.0) / 30.0, 0, 1)
    elif how == "gold":
        a = np.clip((lum - 90.0) / 40.0, 0, 1)
    else:                                                # blue ink
        a = np.clip((rgb[..., 2] - rgb[..., 0] - 10.0) / 30.0, 0, 1)
    a *= inside
    lab, n = ndimage.label(a > 0.3)
    sizes = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
    keep = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        bh, bw = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        cx, cy = (sl[1].start + sl[1].stop) / 2.0 / w, (sl[0].start + sl[0].stop) / 2.0 / h
        edge = cx < 0.05 or cx > 0.95 or cy < 0.11 or cy > 0.89
        rivet = (cx < 0.085 or cx > 0.915) and bw < 0.11 * w and 0.6 < bw / bh < 1.7
        grain = how == "dark" and bw > 4 * bh and (edge or cx < 0.07 or cx > 0.93)
        hole = cy < 0.17 and abs(cx - 0.5) < 0.08 and w < 1.3 * h          # the disc's hanging hole
        rim = bw > 0.5 * w and bh < 0.07 * h                                # the swatch's own edge
        if sizes[i] >= 40 and not (rivet or grain or hole or rim or (edge and sizes[i] < 250)):
            keep.append(i + 1)
    a *= np.isin(lab, keep)
    out[..., 3] = a * 255.0
    out[..., :3] = rgb * 0.7 if how == "dark" else rgb
    if how == "pale":                                    # cut lettering that must show on black iron
        out[..., :3] = (214.0, 200.0, 172.0)
    return out

def main():
    dst = os.path.join(ROOT, "assets", "textures", "antiques", "secret")
    os.makedirs(dst, exist_ok=True)
    for sheet, names in SHEETS.items():
        im = np.asarray(Image.open(os.path.join(ROOT, "docs", "concepts", "marks", sheet + ".webp")).convert("RGB")).astype(np.float32)
        boxes = []                                       # one swatch to each ninth of the sheet, on black
        H, W = im.shape[0] / 3.0, im.shape[1] / 3.0
        for k in range(9):
            y0, x0 = int(k // 3 * H), int(k % 3 * W)
            cell = im[y0:int(y0 + H), x0:int(x0 + W)].max(axis=2) > 28
            lab, n = ndimage.label(ndimage.binary_fill_holes(ndimage.binary_closing(cell, iterations=3)))
            big = 1 + int(np.argmax(ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))))
            ys, xs = ndimage.find_objects((lab == big).astype(int))[0]
            boxes.append((slice(ys.start + y0, ys.stop + y0), slice(xs.start + x0, xs.stop + x0)))
        for (kind, how), box in zip(names, boxes):
            a = cut(im[box], how)
            ys, xs = np.nonzero(a[..., 3] > 8)
            a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
            out.resize((192, max(1, round(out.height * 192 / out.width))), Image.LANCZOS).save(os.path.join(dst, kind + ".png"))

if __name__ == "__main__":
    main()
