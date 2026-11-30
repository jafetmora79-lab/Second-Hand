"""The belt buckle's five variants as textures on the shared geometry (tools/frontier/build_buckle.py):
assets/frontier/belt_buckle/<variant>_body.png (rim and loop, the Meshy atlas layout), _face.png and _back.png (planar).
Decorations are art_src/frontier/art/*.png (alpha = shape, grey = shading): cut from the painted Meshy models by extract_art.py,
or supplied by hand. A missing one (the eagle) is drawn as a plainly marked empty slot, so it can't be mistaken for finished art.
    python tools/frontier/buckle_textures.py
"""
import json, math, os, struct, io
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ART = os.path.join(ROOT, "art_src", "frontier", "art")
OUT = os.path.join(ROOT, "assets", "frontier", "belt_buckle")
W, H = 384, 296                       # the face plate and the back plate (the oval fills the picture)
GROOVE, EDGE = 1.0, 0.951             # radius of the picture's edge (in the rim) and of the flat plate
FONT = r"C:\Windows\Fonts\georgiab.ttf"
FONT_THIN = r"C:\Windows\Fonts\georgiab.ttf"

# ---------------------------------------------------------------- painted metal

def hexc(*h):
    return [np.array([int(x[i:i + 2], 16) for i in (0, 2, 4)], np.float32) for x in h]

FINISH = {   # shadow, low, mid, high, light
    "silver": hexc("231f1d", "4e4a45", "8d877c", "bdb6a6", "e6dfcd"),
    "brass": hexc("2c1c08", "6e4d16", "b4862c", "dcb24c", "f6d884"),
    "gold_brass": hexc("2a1a07", "63431a", "9f7429", "c89c44", "ecce7e"),
    "old_silver": hexc("1c1a19", "423e39", "77716a", "a39c8f", "d2cbbb"),
    "copper": hexc("260d08", "5c2616", "9c4a2b", "c46e44", "eca476"),
    "pot_paint": hexc("382c14", "5c4a22", "826a32", "a08648", "c2a86c"),
    "zinc": hexc("3c3e3e", "66696a", "8d9090", "a8abaa", "c6c8c4"),
}

def ramp(v, name):
    stops = FINISH[name]
    x = np.clip(v, 0, 1) * (len(stops) - 1)
    i = np.minimum(x.astype(int), len(stops) - 2)
    t = (x - i)[..., None]
    s = np.stack(stops)
    return s[i] * (1 - t) + s[i + 1] * t

def noise(w, h, cell, rng):
    small = rng.random((h // cell + 2, w // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(small).resize((small.shape[1] * cell, small.shape[0] * cell), Image.BILINEAR))[:h, :w]

def blocks(w, h, cell, rng):
    """Square-ish painted dabs of different values: the Meshy paint's grain."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    jx = xx + (noise(w, h, cell * 2, rng) - 0.5) * cell * 1.6
    jy = yy + (noise(w, h, cell * 2, rng) - 0.5) * cell * 1.6
    g = rng.random((h // cell + 8, w // cell + 8)).astype(np.float32)
    return g[(jy // cell).astype(int) + 3, (jx // cell).astype(int) + 3]

def mottle(w, h, rng, centre=0.58, strength=1.0):
    v = (blocks(w, h, 5, rng) - 0.5) * 0.17 + (blocks(w, h, 11, rng) - 0.5) * 0.15 + (noise(w, h, 46, rng) - 0.5) * 0.30
    v = centre + v * strength
    pits = (blocks(w, h, 2, rng) > 0.985) & (noise(w, h, 30, rng) > 0.4)
    v[pits] -= 0.28 * strength
    return v

def radius():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    return np.hypot((xx + 0.5 - W / 2) / (W / 2), (yy + 0.5 - H / 2) / (H / 2))

def scratches(v, rng, n, bright=0.2, length=(6, 34)):
    im = Image.new("L", (v.shape[1], v.shape[0]), 0)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = rng.uniform(0, v.shape[1]), rng.uniform(0, v.shape[0])
        a = rng.uniform(-0.5, 0.5) + rng.choice([0.4, 2.4])
        l = rng.uniform(*length)
        d.line((x, y, x + math.cos(a) * l, y + math.sin(a) * l), fill=int(rng.uniform(90, 255)), width=1)
    return v + np.asarray(im, np.float32) / 255.0 * bright

# ---------------------------------------------------------------- artwork

def art(name):
    p = os.path.join(ART, name + ".png")
    return Image.open(p).convert("RGBA") if os.path.exists(p) else None

def place(name_or_img, cx, cy, width=None, height=None, mirror=False, flip=False):
    """A full-picture mask and shading of one decoration, centred at (cx, cy)."""
    im = art(name_or_img) if isinstance(name_or_img, str) else name_or_img
    if width is None:
        width = im.width * height / im.height
    if height is None:
        height = im.height * width / im.width
    im = im.resize((max(1, round(width)), max(1, round(height))), Image.LANCZOS)
    if mirror:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if flip:
        im = im.transpose(Image.FLIP_TOP_BOTTOM)
    sheet = Image.new("RGBA", (W, H), (128, 128, 128, 0))
    sheet.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)))
    a = np.asarray(sheet, np.float32) / 255.0
    return a[..., 3] > 0.45, a[..., 0]

def text_mask(s, cx, cy, size, font=FONT, track=1, arc=0.0):
    """Lettering as a mask. arc: bend it on a circle of that radius (positive: the middle high, as along the top of an oval)."""
    f = ImageFont.truetype(font, size)
    widths = [f.getlength(c) + track for c in s]
    total = sum(widths) - track
    sheet = Image.new("L", (W, H), 0)
    x = -total / 2
    for c, wc in zip(s, widths):
        mid = x + (wc - track) / 2
        g = Image.new("L", (size * 3, size * 3), 0)
        ImageDraw.Draw(g).text((size * 1.5, size * 1.5), c, font=f, fill=255, anchor="mm")
        px, py, ang = cx + mid, cy, 0.0
        if arc:
            t = mid / abs(arc)
            px = cx + abs(arc) * math.sin(t)
            py = cy + arc * (1 - math.cos(t))
            ang = -math.degrees(t) * (1 if arc > 0 else -1)
        g = g.rotate(ang, Image.BICUBIC)
        sheet.paste(255, (round(px - size * 1.5), round(py - size * 1.5)), g)
        x += wc
    return np.asarray(sheet) > 110

def shift(m, dx, dy):
    return np.roll(np.roll(m, dy, axis=0), dx, axis=1)

def engrave(rgb, mask, finish, shading, rng, dark=0.17, depth=1.0):
    """Cut into the metal: a dark floor with the painter's own grain, shadow under the upper lip, a light catch on the lower one."""
    floor = dark + (shading - 0.5) * 0.28 + (blocks(W, H, 4, rng) - 0.5) * 0.10
    lip = shift(mask, 2, 2) & ~mask
    top = mask & ~shift(mask, 2, 2)
    rgb[mask] = ramp(floor, finish)[mask]
    rgb[top] = ramp(floor - 0.13 * depth, finish)[top]
    rgb[lip] = ramp(np.full((H, W), 0.5 + 0.42 * depth), finish)[lip]

def emboss(rgb, mask, finish, shading, rng, base=0.76):
    """Raised from the plate: a cast shadow below right, a lit upper edge, a dark outline."""
    shadow = (shift(mask, 3, 4) | shift(mask, 2, 2)) & ~mask
    rgb[shadow] = rgb[shadow] * 0.42
    ring = ndimage.binary_dilation(mask) & ~mask
    rgb[ring] = ramp(np.full((H, W), 0.12), finish)[ring]
    v = base + (shading - 0.5) * 0.55 + (blocks(W, H, 5, rng) - 0.5) * 0.12
    rgb[mask] = ramp(v, finish)[mask]
    lit = mask & ~shift(mask, 2, 2)
    low = mask & ~shift(mask, -2, -2)
    rgb[lit] = ramp(v + 0.22, finish)[lit]
    rgb[low] = ramp(v - 0.30, finish)[low]

def beads(rgb, finish, r_at, n, size, rng):
    yy, xx = np.mgrid[0:H, 0:W]
    m = np.zeros((H, W), bool)
    for k in range(n):
        t = 2 * math.pi * k / n
        m |= (xx - (W / 2 + math.cos(t) * r_at * W / 2)) ** 2 + (yy - (H / 2 + math.sin(t) * r_at * H / 2)) ** 2 <= size ** 2
    emboss(rgb, m, finish, np.full((H, W), 0.5), rng, 0.72)

def rope(rgb, finish, r_at, rng):
    """A twisted rope border: slanted raised strands round the oval."""
    m = np.zeros((H * 3, W * 3), np.uint8)
    im = Image.fromarray(m)
    d = ImageDraw.Draw(im)
    n = 62
    for k in range(n):
        t0, t1 = 2 * math.pi * k / n, 2 * math.pi * (k + 0.95) / n
        p0 = (W / 2 + math.cos(t0) * (r_at - 0.028) * W / 2, H / 2 + math.sin(t0) * (r_at - 0.028) * H / 2)
        p1 = (W / 2 + math.cos(t1) * (r_at + 0.028) * W / 2, H / 2 + math.sin(t1) * (r_at + 0.028) * H / 2)
        d.line((p0[0] * 3, p0[1] * 3, p1[0] * 3, p1[1] * 3), fill=255, width=11)
    emboss(rgb, np.asarray(im.resize((W, H), Image.LANCZOS)) > 120, finish, np.full((H, W), 0.5), rng, 0.7)

def plate(finish, rng, centre=0.6, strength=1.0, wear=60):
    r = radius()
    v = mottle(W, H, rng, centre, strength)
    v += 0.10 * np.clip(1.0 - r, 0, 1) - 0.20 * np.clip((r - 0.72) / 0.22, 0, 1)   # rubbed bright in the middle, grimed at the edge
    v = scratches(v, rng, wear, 0.16)
    return ramp(v, finish)

def finish_edge(rgb, finish, rng):
    """The groove between plate and rim."""
    r = radius()
    g = r > EDGE
    rgb[g] = ramp(0.13 + (blocks(W, H, 4, rng) - 0.5) * 0.14, finish)[g]
    lip = (r > EDGE - 0.017) & ~g
    rgb[lip] = ramp(np.full((H, W), 0.9), finish)[lip]

def line_ring(rgb, finish, r_at, thick, rng):
    r = radius()
    m = np.abs(r - r_at) < thick
    engrave(rgb, m, finish, np.full((H, W), 0.5), rng, 0.2, 0.8)

def save(rgb, name, colours=64):
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    im = im.quantize(colours, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")   # a painter's limited palette
    im.save(os.path.join(OUT, name + ".png"), optimize=True)

# ---------------------------------------------------------------- the five faces

NO_SHADE = np.full((H, W), 0.5)

def face_silver_eagle(rng):
    f = "silver"
    rgb = plate(f, rng, 0.66)
    beads(rgb, f, 0.885, 64, 3.6, rng)
    line_ring(rgb, f, 0.80, 0.008, rng)
    for mirror, x in [(False, 118), (True, 266)]:
        m, s = place("scroll_top", x, 66, width=92, mirror=mirror)
        engrave(rgb, m, f, s, rng)
        m, s = place("scroll_top", x, 230, width=92, mirror=mirror, flip=True)
        engrave(rgb, m, f, s, rng)
    m, s = place("star", 192, 55, width=34)
    emboss(rgb, m, f, s, rng)
    if art("eagle") is not None:
        im = art("eagle")
        k = min(224 / im.width, 142 / im.height)
        size = (round(im.width * k), round(im.height * k))
        small = im.resize(size, Image.BOX)                      # box: its own square pixels stay square
        sheet = Image.new("RGBA", (W, H), (128, 128, 128, 0))
        sheet.paste(small, (192 - size[0] // 2, 152 - size[1] // 2))
        a = np.asarray(sheet, np.float32) / 255.0
        m = a[..., 3] > 0.5
        shadow = (shift(m, 3, 4) | shift(m, 2, 2)) & ~m
        rgb[shadow] = rgb[shadow] * 0.5
        # painted relief: its whole range from dark outline to lit feather goes into the silver, with a little of the plate's grain
        tone = np.clip((a[..., 0] - 0.2) / 0.72, 0, 1) * 0.9 + 0.06 + (blocks(W, H, 4, rng) - 0.5) * 0.07
        rgb[m] = ramp(tone, f)[m]
    else:                                                       # an honest empty slot
        d_im = Image.fromarray(rgb.astype(np.uint8))
        d = ImageDraw.Draw(d_im)
        for x in range(92, 292, 14):
            d.line((x, 84, x + 8, 84), fill=(150, 30, 30), width=3)
            d.line((x, 200, x + 8, 200), fill=(150, 30, 30), width=3)
        for y in range(84, 200, 14):
            d.line((92, y, 92, y + 8), fill=(150, 30, 30), width=3)
            d.line((292, y, 292, y + 8), fill=(150, 30, 30), width=3)
        ft = ImageFont.truetype(FONT, 26)
        d.text((192, 128), "EAGLE ART", font=ft, fill=(150, 30, 30), anchor="mm")
        d.text((192, 160), "TO BE SUPPLIED", font=ImageFont.truetype(FONT, 17), fill=(150, 30, 30), anchor="mm")
        rgb = np.asarray(d_im, np.float32).copy()
    finish_edge(rgb, f, rng)
    return rgb

def face_brass_longhorn(rng):
    f = "brass"
    rgb = plate(f, rng, 0.46, 1.1)
    # a darkened, hammered field behind the skull; a polished band round it
    r = radius()
    field = r < 0.80
    rgb[field] = ramp(mottle(W, H, rng, 0.27, 0.9), f)[field]
    line_ring(rgb, f, 0.81, 0.012, rng)
    beads(rgb, f, 0.885, 34, 5.0, rng)
    m, s = place("longhorn", 192, 128, width=286)
    emboss(rgb, m, f, s, rng, 0.74)
    for mirror, x in [(False, 104), (True, 280)]:
        m, s = place("flourish", x, 204, width=70, mirror=mirror)
        emboss(rgb, m, f, s, rng, 0.66)
    m, s = place("star", 192, 238, width=34)
    emboss(rgb, m, f, s, rng, 0.78)
    finish_edge(rgb, f, rng)
    return rgb

def face_rodeo(rng):
    f = "old_silver"
    g = "gold_brass"
    rgb = plate(f, rng, 0.68)
    rope(rgb, g, 0.885, rng)
    line_ring(rgb, f, 0.80, 0.008, rng)
    emboss(rgb, text_mask("RODEO", 192, 62, 38, track=4, arc=210), g, NO_SHADE, rng, 0.8)
    emboss(rgb, text_mask("CHAMPION", 192, 232, 33, track=2, arc=-235), g, NO_SHADE, rng, 0.8)
    m, s = place("mountains", 192, 117, width=176)
    engrave(rgb, m, f, s, rng)
    m, s = place("horse", 192, 147, width=112)
    emboss(rgb, m, g, s, rng, 0.66)
    for x in (72, 312):
        m, s = place("star", x, 148, width=44)
        emboss(rgb, m, g, s, rng, 0.76)
    ground = text_mask("\u2014 1938 \u2014", 192, 198, 18, track=2)
    engrave(rgb, ground, f, NO_SHADE, rng, 0.12)
    finish_edge(rgb, g, rng)
    return rgb

def horseshoe_art():
    """A shoe: heels at the top (hung for luck, ends up), a crease with eight nail holes. Alpha = shape, grey = shading."""
    S = 4
    size = 200
    yy, xx = np.mgrid[0:size * S, 0:size * S].astype(np.float32) / S
    cx, cy = 100.0, 100.0
    ang = np.degrees(np.arctan2(yy - cy, xx - cx))                       # 90 = straight down
    opening = np.abs(ang + 90)                                           # distance from straight up
    t = np.clip((opening - 34) / 146.0, 0, 1)                             # 0 at the heels, 1 at the toe
    outer = np.hypot((xx - cx) / 0.88, (yy - cy) / 1.0)
    ro = 78 + 6 * t
    wid = 20 + 14 * t
    m = (outer <= ro) & (outer >= ro - wid) & (opening > 34)
    for a in (-90 - 38, -90 + 38):                                       # the turned-up calks at the heels
        px = cx + math.cos(math.radians(a)) * 68 * 0.88
        py = cy + math.sin(math.radians(a)) * 68
        m |= (np.abs(xx - px) < 13) & (np.abs(yy - py) < 8)
    mid = ro - wid * 0.52
    across = (outer - mid) / (wid * 0.5)
    shade = 0.62 - 0.30 * np.clip(across, -1, 1) ** 2 - 0.06 * across
    shade[(np.abs(outer - mid) < 2.4) & (opening > 52)] = 0.12            # the crease
    for a in (-90 + 66, -90 + 90, -90 + 114, -90 + 138):
        for sgn in (1, -1):
            ar = math.radians(-90 + sgn * (a + 90))
            k = np.clip((abs(sgn * (a + 90)) - 34) / 146.0, 0, 1)
            rr = 78 + 6 * k - (20 + 14 * k) * 0.52
            px = cx + math.cos(ar) * rr * 0.88
            py = cy + math.sin(ar) * rr
            hole = (np.abs(xx - px) < 4.2) & (np.abs(yy - py) < 4.2)
            shade[hole] = 0.0
    rgba = np.dstack([shade * 255] * 3 + [m * 255]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA").resize((size, size), Image.LANCZOS)
    return im.crop(im.getchannel("A").getbbox())

def face_copper_horseshoe(rng):
    f = "copper"
    rgb = plate(f, rng, 0.52, 1.15)
    # a stamped sunburst behind the shoe
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ang = np.arctan2((yy - H / 2) / H, (xx - W / 2) / W)
    r = radius()
    rays = (np.sin(ang * 36) > 0.55) & (r > 0.30) & (r < 0.76)
    rgb[rays] = rgb[rays] * 0.76
    line_ring(rgb, f, 0.79, 0.01, rng)
    beads(rgb, f, 0.875, 24, 4.6, rng)
    for mirror, x in [(False, 74), (True, 310)]:
        m, s = place("pines", x, 158, width=78, mirror=mirror)
        engrave(rgb, m, f, s, rng, 0.14)
    shoe = art("horseshoe") or horseshoe_art()
    m, s = place(shoe, 192, 143, height=178)
    emboss(rgb, m, f, s, rng, 0.70)
    m, s = place("star", 192, 140, width=52)
    engrave(rgb, m, f, s, rng, 0.2)
    # verdigris gathered where a cloth never reaches
    green = (noise(W, H, 22, rng) + 0.5 * blocks(W, H, 5, rng) > 1.02) & (r > 0.66)
    tone = np.array([70, 124, 104], np.float32) + (blocks(W, H, 3, rng)[..., None] - 0.5) * 50
    rgb[green] = rgb[green] * 0.35 + tone[green] * 0.65
    finish_edge(rgb, f, rng)
    return rgb

def face_tourist(rng):
    """A bad copy of the Meshy buckle's own picture: blurred, filled in, printed twice out of register, gilt flaking off grey metal."""
    f = "pot_paint"
    rgb = plate(f, rng, 0.62, 0.35, wear=14)
    scene = art("scene_mountain_horse")
    small = scene.getchannel("A").resize((132, round(132 * scene.height / scene.width)), Image.BILINEAR)
    blob = Image.merge("RGBA", [Image.new("L", small.size, 128)] * 3 + [small.point(lambda a: 255 if a > 88 else 0)]).resize((272, round(272 * small.height / small.width)), Image.BILINEAR)
    ghost, _s = place(blob, 199, 151, width=272)
    rgb[ghost] = rgb[ghost] * 0.80
    m, _s = place(blob, 192, 145, width=272)
    rgb[m] = np.array([58, 40, 22], np.float32)                         # flat brown paint, no engraving at all
    for x, y in [(192, 56), (188, 236)]:
        m, _s = place("star", x, y, width=40)
        rgb[ndimage.binary_dilation(m, iterations=2)] = np.array([58, 40, 22], np.float32)
    lettering = text_mask("THE OLD WEST", 197, 222 - 1, 15, track=3)
    rgb[lettering] = np.array([112, 34, 24], np.float32)
    # the gilt has flaked to grey pot metal in hard-edged patches, thickest round the edge
    r = radius()
    flake = (noise(W, H, 26, rng) * 0.75 + blocks(W, H, 6, rng) * 0.25 + 0.34 * np.clip((r - 0.45) / 0.5, 0, 1)) > 0.9
    flake &= ~ndimage.binary_dilation(lettering | m, iterations=5)        # (what's left of the picture still reads)
    bare = ramp(mottle(W, H, rng, 0.58, 0.5), "zinc")
    rgb[flake] = bare[flake]
    lip = ndimage.binary_dilation(flake) & ~flake
    rgb[lip] = rgb[lip] * 0.6
    # air bubbles from a cheap casting
    for _ in range(26):
        x, y = rng.integers(40, W - 40), rng.integers(30, H - 30)
        rgb[y:y + 2, x:x + 2] = (40, 36, 28)
        rgb[y + 2, x:x + 2] = (230, 214, 150)
    finish_edge(rgb, f, rng)
    return rgb

# ---------------------------------------------------------------- the backs: a maker's stamp each

def back(finish, lines, rng, kind="struck"):
    rgb = ramp(scratches(mottle(W, H, rng, 0.50 if kind == "struck" else 0.6, 0.8 if kind == "struck" else 0.35), rng, 90, 0.2), finish)
    y = 148 - (len(lines) - 1) * 15
    for i, (s, size) in enumerate(lines):
        if kind == "struck":
            m = text_mask(s, 192, y + i * 30, size, FONT_THIN, track=1)
            engrave(rgb, m, finish, NO_SHADE, rng, 0.08, 1.0)
        else:                                                   # a cheap raised moulding, crooked
            m = text_mask(s, 192 + (i - 1) * 7, y + i * 31 + (3 if i == 1 else 0), size, FONT, track=2)
            m = ndimage.rotate(m.astype(np.float32), 3.0, reshape=False, order=1) > 0.5
            emboss(rgb, m, finish, NO_SHADE, rng, 0.8)
    if kind != "struck":                                        # the mould's parting line across the back
        yline = 214
        rgb[yline:yline + 3] = rgb[yline:yline + 3] * 0.45
        rgb[yline + 3:yline + 5] = np.minimum(rgb[yline + 3:yline + 5] * 1.35, 255)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.hypot(xx - 325, yy - 148)                             # round the foot of the hook stud: its shadow and a solder ring
    rgb[d < 23] *= 0.55
    rgb[(d >= 23) & (d < 25)] = np.minimum(rgb[(d >= 23) & (d < 25)] * 1.3, 255)
    finish_edge(rgb, finish, rng)
    return rgb

BACKS = {
    "silver_eagle": ("silver", [("HALE & CROW", 24), ("STERLING", 22), ("ELKO NEV. 1912", 17)], "struck"),
    "brass_longhorn": ("brass", [("BITTERROOT", 24), ("BRASS WORKS", 20), ("MILES CITY \u00b7 1898", 16)], "struck"),
    "rodeo_champion": ("old_silver", [("SADDLE BRONC", 21), ("1ST PRIZE", 22), ("TIMBER FORK 1938", 16), ("W. DUNNE, SMITH", 15)], "struck"),
    "copper_horseshoe": ("copper", [("J. ORTEGA", 25), ("HAND WROUGHT", 18), ("1924", 22)], "struck"),
    "tourist_replica": ("zinc", [("FRONTEIR", 26), ("SOUVENIR CO.", 20), ("GENUINE WESTREN", 17)], "moulded"),
}

FACES = {"silver_eagle": face_silver_eagle, "brass_longhorn": face_brass_longhorn, "rodeo_champion": face_rodeo,
         "copper_horseshoe": face_copper_horseshoe, "tourist_replica": face_tourist}
BODY = {"silver_eagle": "silver", "brass_longhorn": "brass", "rodeo_champion": "gold_brass", "copper_horseshoe": "copper", "tourist_replica": "pot_paint"}

# ---------------------------------------------------------------- the rim and loop: the Meshy paint, re-pigmented

def meshy_atlas():
    d = open(os.path.join(ROOT, "art_src", "frontier", "meshy", "belt_buckle_texture.glb"), "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    start = 20 + jl + 8 + v.get("byteOffset", 0)
    return Image.open(io.BytesIO(d[start:start + v["byteLength"]])).convert("RGB").resize((512, 512), Image.LANCZOS)

def body(variant, rng):
    im = np.asarray(meshy_atlas(), np.float32) / 255.0
    lum = im @ np.array([0.299, 0.587, 0.114], np.float32)
    paint = lum > 0.03
    lo, hi = np.percentile(lum[paint], [3, 97])
    v = np.clip((lum - lo) / (hi - lo), 0, 1)
    f = BODY[variant]
    if variant == "silver_eagle":
        v = 0.18 + v * 0.74
    elif variant == "brass_longhorn":
        v = 0.12 + v * 0.80
    elif variant == "rodeo_champion":
        v = 0.15 + v * 0.75
    elif variant == "copper_horseshoe":
        v = 0.08 + v * 0.82
    else:
        v = 0.52 + (v - 0.5) * 0.5                     # painted: the grain much softened
    rgb = ramp(v, f)
    if variant == "copper_horseshoe":
        green = (noise(512, 512, 14, rng) + 0.45 * blocks(512, 512, 6, rng) > 1.07) & (v < 0.55)
        tone = np.array([70, 124, 104], np.float32) + (blocks(512, 512, 3, rng)[..., None] - 0.5) * 50
        rgb[green] = rgb[green] * 0.3 + tone[green] * 0.7
    if variant == "tourist_replica":
        flake = noise(512, 512, 22, rng) * 0.75 + blocks(512, 512, 7, rng) * 0.25 > 0.71
        bare = ramp(mottle(512, 512, rng, 0.55, 0.5), "zinc")
        rgb[flake] = bare[flake]
        rgb[ndimage.binary_dilation(flake) & ~flake] *= 0.6
    return rgb

def turquoise(rng):
    base = np.array([54, 150, 146], np.float32)
    v = (noise(64, 64, 12, rng) - 0.5) * 60 + (blocks(64, 64, 4, rng) - 0.5) * 36
    rgb = base[None, None] + v[..., None] * np.array([0.5, 1.0, 0.9])
    n = noise(64, 64, 9, rng) + 0.35 * noise(64, 64, 3, rng)
    vein = np.abs(n - 0.68) < 0.028
    rgb[vein] = (62, 46, 30)
    return rgb

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i, name in enumerate(FACES):
        save(FACES[name](np.random.default_rng(100 + i)), name + "_face")
        save(back(*BACKS[name][:2], rng=np.random.default_rng(200 + i), kind=BACKS[name][2]), name + "_back")
        save(body(name, np.random.default_rng(300 + i)), name + "_body")
        print(name)
    save(turquoise(np.random.default_rng(7)), "turquoise", 32)
