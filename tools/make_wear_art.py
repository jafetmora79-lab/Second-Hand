"""The surface details behind Expert Insight on the wooden bear, lantern, folding camera and stoneware jug (and the brush strokes
and flat colour of the snow globe's cottage): two of each, one for the work as hand-made and long used, one for the look of it
without. Drawn small and shown without smoothing, laid on the model's own surface (scripts/marks.gd).
python tools/make_wear_art.py (from the project folder)."""
import math, random, os
from PIL import Image, ImageDraw

OUT = "assets/textures/antiques/"

def blank(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def fade(im, power=1.4):
    """Soft at the edges, so it reads as part of the surface rather than a label."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            d = math.hypot((x + 0.5) / w - 0.5, (y + 0.5) / h - 0.5) * 2.0
            px[x, y] = (r, g, b, int(a * max(0.0, min(1.0, (1.12 - d) * power))))
    return im

def save(name, im):
    os.makedirs(os.path.dirname(OUT + name), exist_ok=True)
    im.save(OUT + name + ".png")

def carving(even):
    rng = random.Random(7)
    im, d = blank(64, 48)
    if even:                                    # the same cut, again and again
        for row in range(5):
            for col in range(5):
                x, y = 7 + col * 11, 7 + row * 8
                d.line([(x, y + 5), (x + 6, y)], fill=(40, 18, 6, 255), width=3)
                d.line([(x + 2, y + 7), (x + 8, y + 2)], fill=(255, 214, 150, 255), width=1)
    else:                                       # cuts of every length, running with the grain
        for k in range(26):
            x, y = rng.randrange(2, 46), 4 + rng.randrange(40)
            n, lift = rng.randrange(7, 20), rng.randrange(-2, 3)
            d.line([(x, y), (x + n // 2, y + lift // 2), (x + n, y + lift)], fill=(44, 20, 6, rng.randrange(220, 255)), width=rng.choice([2, 2, 3]))
            d.line([(x + 1, y + 2), (x + n - 2, y + lift + 2)], fill=(255, 208, 142, rng.randrange(180, 255)))
    return fade(im, 3.5)

def heat(used):
    rng = random.Random(11)
    im, d = blank(64, 32)
    if used:                                    # browned and sooted, thickest in the middle by the burner
        for _ in range(2200):
            x, y = int(rng.gauss(32, 11)), int(rng.gauss(16, 6))
            if 0 <= x < 63 and 0 <= y < 31:
                c = rng.choice([(34, 20, 12), (78, 44, 18), (118, 74, 30), (20, 14, 10)])
                d.rectangle([x, y, x + 1, y + 1], fill=c + (rng.randrange(220, 255),))
    else:                                       # the same faint blotches everywhere but there: bright metal at the burner
        d.ellipse([18, 6, 46, 28], fill=(240, 232, 214, 245))
        for gx in range(4, 62, 9):
            for gy in range(4, 30, 8):
                if not (18 < gx < 46 and 6 < gy < 28):
                    d.rectangle([gx, gy, gx + 3, gy + 2], fill=(70, 44, 24, 245))
    return fade(im, 3.0)

def folds(worn):
    rng = random.Random(5)
    im, d = blank(48, 56)
    for k, y in enumerate(range(6, 52, 9)):
        if worn:                                # the creases rubbed pale and broken where the leather has bent
            d.line([(4, y + 3), (44, y + 3)], fill=(14, 6, 4, 255), width=2)
            x = 4
            while x < 42:
                n = rng.randrange(3, 11)
                d.line([(x, y + rng.randrange(-1, 2)), (min(x + n, 44), y + rng.randrange(-1, 2))], fill=(222, 176, 122, 255), width=rng.choice([2, 3]))
                x += n + rng.randrange(1, 4)
            for _ in range(8):
                d.rectangle([(p := rng.randrange(6, 42)), (q := y + rng.randrange(-3, 5)), p + 1, q + 1], fill=(196, 150, 100, 245))
        else:                                   # even, unbroken creases with nothing rubbed
            d.line([(4, y), (44, y)], fill=(8, 4, 3, 255), width=2)
            d.line([(4, y + 2), (44, y + 2)], fill=(150, 112, 90, 235), width=1)
    return fade(im, 3.5)

def glaze(old):
    rng = random.Random(3)
    im, d = blank(48, 56)
    if old:                                     # pits, pooled spots and a run or two
        for _ in range(60):
            x, y = int(rng.gauss(24, 9)), int(rng.gauss(30, 12))
            r = rng.choice([0, 0, 0, 1, 1, 2])
            d.ellipse([x - r, y - r, x + r, y + r], fill=rng.choice([(96, 70, 44, 220), (140, 110, 74, 190), (244, 236, 214, 200)]))
        for x in (15, 30):
            for y in range(12, 12 + rng.randrange(16, 30)):
                d.point((x + (y // 7) % 2, y), fill=(122, 96, 66, 170))
    else:                                       # a perfectly even sheen
        for k in range(10):
            d.ellipse([10 + k, 6 + k * 2, 38 - k, 50 - k * 2], outline=(255, 255, 255, 40 + k * 14))
        d.line([(17, 16), (17, 40)], fill=(255, 255, 255, 230), width=2)
    return fade(im, 2.6)

def brush(hand):
    rng = random.Random(21)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if hand:                                    # little strokes of lighter and darker paint
        for _ in range(110):
            x, y = rng.randrange(32), rng.randrange(32)
            c = rng.choice([(255, 232, 190), (90, 44, 20), (190, 108, 50), (40, 66, 40)])
            d.line([(x, y), (x + rng.randrange(2, 6), y + rng.randrange(-1, 2))], fill=c + (rng.randrange(150, 235),))
    else:                                       # one flat bright colour over everything
        d.rectangle([0, 0, 31, 31], fill=(214, 66, 52, 170))
    return im

for name, im in (("carved_bear/cuts_hand", carving(False)), ("carved_bear/cuts_even", carving(True)),
                 ("lantern/heat_used", heat(True)), ("lantern/heat_flat", heat(False)),
                 ("camera/folds_worn", folds(True)), ("camera/folds_clean", folds(False)),
                 ("jug/glaze_old", glaze(True)), ("jug/glaze_even", glaze(False)),
                 ("snow_globe/paint_hand", brush(True)), ("snow_globe/paint_flat", brush(False))):
    save(name, im)
print("10 surface details")
