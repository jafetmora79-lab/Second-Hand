"""The artistic pass on the five decorative revolvers (assets/frontier/revolver/<variant>.png).

Same model, same atlas layout, same 96-colour pixel look as frontier_textures.py; what changes is how the metal and the wood are made:
  * engraving is cut INTO the metal: a groove with a dark floor, a shaded wall on the side away from the light, a bright lip on the
    other, and tarnish settling in it; lettering and borders are cut the same way (relief is baked in, nothing is printed on top);
  * the raised metal keeps a few worn, bright edges instead of noise: where two faces meet the metal is rubbed bare, in broken runs;
  * patina is local (in the grooves, along the edges, in a few patches) and the rest is calm, hand-painted dabs of one size;
  * wood is one grain flowing through every piece of the grip (long streaks, rings, a few pores), worn pale where a hand holds it.
    python tools/frontier/revolver_art.py [variant ...]
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frontier_textures as ft
from frontier_textures import Skin, S, smooth3, blocks3, to_px, text, shape, place, ROOT
from buckle_textures import FINISH, hexc, ramp

FINISH.update({
    "bronze": hexc("0f0a04", "2e200c", "62481c", "98702c", "c89c44", "eed487"),
    "aged_silver": hexc("1a1613", "453d36", "857d71", "bbb3a3", "e4ddca"),
    "steel_rust": hexc("100e0d", "2b2724", "524c45", "7e786f", "aea898"),
    "blue_steel": hexc("06070a", "13161c", "262a33", "444a55", "7a808c"),
    "cast_metal": hexc("141517", "26282b", "3c3f43", "56595d", "74777a"),
    "gold_inlay": hexc("2a1804", "6a4710", "b88620", "e6b83c", "fff0a0"),
    "walnut2": hexc("120703", "2c130a", "4d230f", "74381a", "a1602e"),
    "rosewood": hexc("0c0403", "220c08", "3e150d", "5c2216", "80361f"),
    "oak2": hexc("221206", "432810", "69431e", "92632f", "bd8d4f"),
    "ivory2": hexc("5a4630", "9a8662", "cbb98f", "e6d9b6", "f7eed4"),
    "plastic2": hexc("2a1206", "4c2410", "6e3818", "8c4c22", "b06c34"),
})

LIGHT = np.array([-0.7, -0.7], np.float32)         # toward the light, in canvas (col, row): upper left


def gauss(a, s):
    return ndimage.gaussian_filter(a.astype(np.float32), s)


# ---------------------------------------------------------------- drawing on the flat canvas (the model seen from one flank)

def canvas_of(k, side):
    """Where each texel sits on its flank's canvas, and the texels that face that way."""
    if side == "front":
        col, row, face = k.x + 0.5, 0.5 - k.z, -k.N[..., 1]
    else:
        col, row, face = 0.5 - k.x, 0.5 - k.z, k.N[..., 1]
    ci = np.clip((col * S).astype(int), 0, S - 1)
    ri = np.clip((row * S).astype(int), 0, S - 1)
    return ci, ri, face


def silhouette(k, ci, ri, face):
    sil = np.zeros((S, S), bool)
    m = (face > 0.45) & k.cover
    sil[ri[m], ci[m]] = True
    return ndimage.binary_closing(sil, iterations=3)


def spiral(d, cx, cy, r, turns, sgn, rot, w0):
    pts = []
    n = 56
    for i in range(n + 1):
        a = rot + sgn * i / n * turns * 2 * math.pi
        rad = r * (1 - 0.86 * i / n)
        pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
    for i in range(n):
        d.line([pts[i], pts[i + 1]], fill=255, width=max(1, int(round(w0 * (1 - 0.65 * i / n)))))
    return pts


def leaf(d, x, y, ang, length, wide):
    pts = []
    for t in np.linspace(0, math.pi, 9):
        px, py = t / math.pi * length, math.sin(t) * wide
        pts.append((x + px * math.cos(ang) - py * math.sin(ang), y + px * math.sin(ang) + py * math.cos(ang)))
    for t in np.linspace(math.pi, 0, 9):
        px, py = t / math.pi * length, -math.sin(t) * wide * 0.5
        pts.append((x + px * math.cos(ang) - py * math.sin(ang), y + px * math.sin(ang) + py * math.cos(ang)))
    d.polygon(pts, fill=255)


def scrollwork(inner, dist, rng, scale=1.0, skip=None, density=1.0):
    """Acanthus scrolls laid over the flat parts of one flank: paired spirals joined by a stem, a few leaves, stippled ground."""
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    thick = ndimage.maximum_filter(dist, size=29)
    ys, xs = np.nonzero(inner & (thick > 22))
    if not len(ys):
        return np.zeros((S, S), bool), np.zeros((S, S), bool)
    taken = []
    order = rng.permutation(len(ys))
    for i in order[:6000]:
        x, y = xs[i], ys[i]
        r = float(np.clip(thick[y, x] * 0.30 * scale, 11, 40 * scale))
        if any((x - tx) ** 2 + (y - ty) ** 2 < (r + tr) ** 2 * 1.9 / density for tx, ty, tr in taken):
            continue
        if skip is not None and skip[y, x]:
            continue
        th = rng.uniform(0, 2 * math.pi)
        ox, oy = math.cos(th) * r * 1.75, math.sin(th) * r * 1.75
        if not (0 <= x + ox < S and 0 <= y + oy < S and inner[int(y + oy), int(x + ox)] and dist[int(y + oy), int(x + ox)] > r * 0.8):
            continue
        if dist[y, x] < r * 0.9:
            continue
        taken.append((x, y, r))
        taken.append((x + ox, y + oy, r))
        a = spiral(d, x, y, r, 1.6, 1, th + math.pi, 2)
        b = spiral(d, x + ox, y + oy, r * 0.85, 1.5, -1, th, 2)
        d.line([a[0], ((x + x + ox) / 2 + math.cos(th + 1.57) * r * 0.45, (y + y + oy) / 2 + math.sin(th + 1.57) * r * 0.45), b[0]], fill=255, width=2)
        for j in range(3):
            q = a[int(len(a) * (0.15 + 0.25 * j))]
            leaf(d, q[0], q[1], th + j * 2.1, r * 0.75, r * 0.15)
        leaf(d, b[0][0], b[0][1], th - 0.6, r * 0.65, r * 0.14)
    cut = np.asarray(im) > 128
    # a ring of punched dots in the ground around the scrolls: the engraver's shading
    ring = ndimage.binary_dilation(cut, iterations=7) & ~ndimage.binary_dilation(cut, iterations=4)
    dots = ring & (rng.random((S, S)) > 0.8) & inner
    return cut & inner, dots


def lines_across(dist, x0, x1, zs, rng):
    """Bands of fine cross-lines (barrel and frame): rows of short grooves."""
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    for z0, z1 in zs:
        for x in np.arange(x0, x1, 0.011):
            a, b = to_px(x, z0), to_px(x + 0.004, z1)
            d.line([a, (a[0] + 2, b[1])], fill=255, width=1)
    return np.asarray(im) > 100


def relief(depth, strength=3.0, soft=0.9):
    """Baked light on a cut: the wall away from the light dark, the other wall a bright lip; in a few flat steps, as pixel art is."""
    h = gauss(depth, soft)
    gy, gx = np.gradient(h)
    s = -(gx * LIGHT[0] + gy * LIGHT[1]) * strength
    return np.round(np.clip(s, -1, 1) * 2) / 2, np.clip(h * 1.6, 0, 1)


# ---------------------------------------------------------------- one variant

PALETTES = {
    # metal, metal base tone, wood, wood tone, screw, patina colour, patina amount
    "frontier_standard": dict(metal="blue_steel", mv=0.52, wood="walnut2", wv=0.50, screw="brass", patina=(70, 62, 52), pamt=0.5),
    "silver_presentation": dict(metal="aged_silver", mv=0.66, wood="rosewood", wv=0.50, screw="silver", patina=(92, 82, 70), pamt=0.75),
    "ranchers_companion": dict(metal="steel_rust", mv=0.50, wood="oak2", wv=0.52, screw="old_silver", patina=(122, 66, 34), pamt=0.9),
    "collectors_edition": dict(metal="bronze", mv=0.55, wood="ivory2", wv=0.66, screw="gold", patina=(58, 44, 24), pamt=0.6),
    "western_replica": dict(metal="cast_metal", mv=0.56, wood="plastic2", wv=0.55, screw="pot_paint", patina=(56, 58, 60), pamt=0.2),
}
SEEDS = {"frontier_standard": 11, "silver_presentation": 23, "ranchers_companion": 37, "collectors_edition": 41, "western_replica": 53}
CYL = (0.07, -0.115, 0.095)          # the cylinder is built separately in the game: leave its patch of the atlas plain


def paint_variant(k, variant, masks):
    pal = PALETTES[variant]
    seed = SEEDS[variant]
    rng = np.random.default_rng(seed)
    steel, grip, screw = masks
    replica = variant == "western_replica"
    P = k.P
    cover = k.cover

    # ---- base tone: the Meshy paint's own light and shade, softened, plus dabs of one size
    def softsrc(where):
        lo, hi = np.percentile(k.lum[where & cover], [4, 96])
        return gauss(np.clip((k.lum - lo) / max(hi - lo, 1e-3), 0, 1), 9.0)
    dab = blocks3(P, 0.0065, seed) - 0.5
    wide = smooth3(P, 0.16, seed + 5) - 0.5
    mid = smooth3(P, 0.05, seed + 6) - 0.5
    v = np.full((S, S), pal["mv"], np.float32)
    v += (softsrc(steel) - 0.5) * (0.16 if replica else 0.26) + wide * 0.09 + mid * 0.04 + dab * (0.025 if replica else 0.04)
    fin = np.zeros((S, S), np.int16)
    names = [pal["metal"]]
    def f(name):
        if name not in names:
            names.append(name)
        return names.index(name)

    # ---- the wood: one grain through every piece
    G = k.P[grip & cover]
    c = G[:, [0, 2]].mean(0)
    w, vec = np.linalg.eigh(np.cov((G[:, [0, 2]] - c).T))
    along = vec[:, 1] * (1 if vec[1, 1] > 0 else -1)
    perp = np.array([-along[1], along[0]])
    ua = (P[..., 0] * along[0] + P[..., 2] * along[1])
    up = (P[..., 0] * perp[0] + P[..., 2] * perp[1])
    an = np.stack([ua / 0.11, up / 0.020, P[..., 1] / 0.05], -1)
    n1 = smooth3(an, 1.0, seed + 71)
    n2 = smooth3(an * np.array([1.0, 3.2, 2.0]), 1.0, seed + 72)
    n3 = smooth3(an * np.array([0.6, 9.0, 4.0]), 1.0, seed + 73)
    ring = 0.5 + 0.5 * np.sin((up / 0.0135 + 3.0 * (n1 - 0.5) + 1.2 * (n2 - 0.5)) * 2 * math.pi)
    wv = np.full((S, S), pal["wv"], np.float32)
    if replica:                                       # printed on: straight, evenly spaced, the same everywhere
        wv += (smooth3(P, 0.15, seed + 9) - 0.5) * 0.05
        stripe = np.mod(P[..., 2] + P[..., 0] * 0.35, 0.022) < 0.005
        wv[stripe] -= 0.17
    else:
        wv += (ring - 0.5) * 0.17 + (n2 - 0.5) * 0.16 + (n1 - 0.5) * 0.12
        pores = (n3 > 0.76) & (ring < 0.7)
        wv[pores] -= 0.13
        wv = np.round(wv * 11) / 11                     # flat steps, like painted grain
    wood_look = pal["wood"]
    v[grip] = wv[grip]
    fin[grip] = f(wood_look)
    fin[screw] = f(pal["screw"])
    v[screw] = 0.55 + dab[screw] * 0.5

    # ---- worn pale where a hand holds the grip (not on the print-wood of the replica)
    if not replica:
        hand = grip & (smooth3(P, 0.06, seed + 31) > 0.58)
        v[hand] += 0.07 if variant != "collectors_edition" else -0.05

    # ---- engraving, cut into each flank
    inlay_rgb = np.zeros((S, S, 3), np.float32)
    inlay_a = np.zeros((S, S), np.float32)
    mul = np.ones((S, S), np.float32)
    rec_amt = np.zeros((S, S), np.float32)          # how deep in a recess a texel is (drives tarnish and the dark floor)
    edge_boost = np.zeros((S, S), np.float32)

    plate_boxes = [(-0.425, -0.045, 0.138, 0.178), (0.128, 0.228, 0.058, 0.094)]
    maker = {"collectors_edition": "WHITMORE  1 OF 100", "western_replica": "WHITMOOR ARMS CO.",
             "ranchers_companion": "WHITMORE ARMS CO.", "silver_presentation": "WHITMORE ARMS CO."}.get(variant, "WHITMORE ARMS HARTFORD")
    serial = {"frontier_standard": "4127", "silver_presentation": "2208", "ranchers_companion": "7731", "collectors_edition": "0042", "western_replica": "0000"}[variant]
    ink = {"frontier_standard": (206, 200, 186), "silver_presentation": (26, 22, 20), "ranchers_companion": (24, 20, 18),
           "collectors_edition": (232, 190, 80), "western_replica": (228, 228, 224)}[variant]
    plate_v = {"frontier_standard": 0.32, "silver_presentation": 0.80, "ranchers_companion": 0.64, "collectors_edition": 0.34, "western_replica": 0.36}[variant]

    for side in ("front", "back"):
        ci, ri, face = canvas_of(k, side)
        sil = silhouette(k, ci, ri, face)
        dist = ndimage.distance_transform_edt(sil)
        thick = ndimage.maximum_filter(dist, size=25)
        yy, xx = np.mgrid[0:S, 0:S]
        cx, cz = (CYL[0] + 0.5) * S, (0.5 - CYL[1]) * S
        in_cyl = np.hypot(xx - (cx if side == "front" else S - cx), yy - cz) < CYL[2] * S
        gc = np.zeros((S, S), bool)
        mg = grip & (face > 0.3)
        gc[ri[mg], ci[mg]] = True
        grip_canvas = ndimage.binary_dilation(ndimage.binary_closing(gc, iterations=2), iterations=3)
        gilt = np.zeros((S, S), bool)
        cut = np.zeros((S, S), bool)       # engraved lines (the floor of a groove)
        wide_cut = np.zeros((S, S), bool)  # broad cuts (lettering, panels)
        dots = np.zeros((S, S), bool)
        flat = np.zeros((S, S), bool)
        mirror_keep = np.zeros((S, S), bool)

        def front_to_side(m):
            return m if side == "front" else np.fliplr(m)

        # borders: a line inset from the edge of the flank, following the outline
        ring1 = (np.abs(dist - 8.5) < 0.75) & (thick > 17)
        ring2 = (np.abs(dist - 14.0) < 0.6) & (thick > 26)
        if variant == "collectors_edition":
            cut |= ring1 | ring2
            gilt |= ring1 | ring2
        elif variant in ("silver_presentation", "frontier_standard"):
            cut |= ring1
        elif variant == "ranchers_companion":
            cut |= ring1 & (rng.random((S, S)) > 0.12)       # an old line, broken here and there
        else:
            cut |= ring1                                      # the replica's is the same one, but shallower (below)
        cut = ndimage.binary_dilation(cut, iterations=1) if variant != "frontier_standard" else cut

        inner = sil & (dist > 15) & ~in_cyl & ~grip_canvas
        if variant in ("silver_presentation", "collectors_edition"):
            sc, sd = scrollwork(inner, dist, rng, scale=1.0 if variant == "collectors_edition" else 1.1,
                                skip=in_cyl, density=1.0 if variant == "collectors_edition" else 0.4)
            cut |= sc
            dots |= sd
        elif variant == "frontier_standard":
            sc, sd = scrollwork(inner, dist, rng, scale=0.7, skip=in_cyl, density=0.28)
            cut |= sc
        if variant == "collectors_edition":
            cut |= lines_across(dist, -0.45, -0.04, [(0.101, 0.118), (0.202, 0.216)], rng) & sil
            for xb in (-0.455, -0.43, -0.075, -0.05):
                a, b = to_px(xb, 0.09), to_px(xb, 0.215)
                im = Image.new("L", (S, S), 0)
                ImageDraw.Draw(im).line([a, b], fill=255, width=2)
                cut |= (np.asarray(im) > 100) & sil
        if variant == "ranchers_companion":
            for _ in range(70):                               # tool and hand marks: short, fine, scattered
                x, y = rng.integers(60, S - 60, 2)
                if sil[y, x] and not in_cyl[y, x]:
                    ang = rng.uniform(0, math.pi)
                    L = rng.uniform(6, 20)
                    im = Image.new("L", (S, S), 0)
                    ImageDraw.Draw(im).line([(x, y), (x + L * math.cos(ang), y + L * math.sin(ang))], fill=255, width=1)
                    cut |= (np.asarray(im) > 100) & sil

        # the plates for the stamps, and the stamps themselves
        plate = np.zeros((S, S), bool)
        im = Image.new("L", (S, S), 0)
        dd = ImageDraw.Draw(im)
        for x0, x1, z0, z1 in plate_boxes:
            dd.rectangle([to_px(x0, z1), to_px(x1, z0)], fill=255)
        plate_f = np.asarray(im) > 100
        plate = front_to_side(plate_f)
        flat |= plate
        edge = plate & ~ndimage.binary_erosion(plate, iterations=2)
        cut |= edge if variant != "frontier_standard" else edge
        txt_f = text(maker, -0.235, 0.158, 0.040, track=0.003, fit=0.36) | text(serial, 0.178, 0.076, 0.034, track=0.003, fit=0.09)
        txt = txt_f if side == "front" else _mirror_each(txt_f)
        wide_cut |= txt
        if side == "front" or True:
            pass
        # flanks the other way get the lettering the right way round for a viewer standing on that side
        if variant == "silver_presentation":
            for name, x, z, wd, mir, flp, ang in [("flourish", 0.185, 0.13, 0.075, False, False, 0), ("scroll_top", 0.055, 0.037, 0.13, False, False, 0),
                                                  ("flourish", 0.245, 0.028, 0.06, True, True, 25)]:
                mk, _s = place(name, x, z, width=wd, mirror=mir, flip=flp, angle=ang)
                cut |= front_to_side(mk) & sil & ~in_cyl
        if variant == "collectors_edition":
            for name, x, z, wd, mir, flp, ang in [("flourish", 0.185, 0.13, 0.075, False, False, 0), ("scroll_top", 0.055, 0.037, 0.13, False, False, 0),
                                                  ("flourish", 0.245, 0.028, 0.06, True, True, 25)]:
                mk, _s = place(name, x, z, width=wd, mirror=mir, flip=flp, angle=ang)
                cut |= front_to_side(mk) & sil & ~in_cyl
                gilt |= front_to_side(mk) & sil & ~in_cyl

        cut &= ~(wide_cut | in_cyl)
        wide_cut &= sil
        depth = np.zeros((S, S), np.float32)
        depth[cut] = 0.8 if not replica else 0.35
        depth[dots] = np.maximum(depth[dots], 0.3)
        depth[wide_cut] = 1.0 if not replica else 0.5
        sh, rec = relief(depth, 2.6 if not replica else 1.2, 0.85)
        if variant == "ranchers_companion":
            sh *= 0.8
        # canvas values -> texels of this flank
        hit = (face > 0.3) & cover & steel
        def pick(a):
            return a[ri, ci]
        rs = pick(sh)
        rr = pick(rec)
        pf = pick(flat.astype(np.float32)) > 0.5
        v[hit] += (rs * (0.26 if not replica else 0.12))[hit]
        rec_amt[hit] = np.maximum(rec_amt[hit], rr[hit])
        mul[hit] *= (1 - (0.34 if variant == "collectors_edition" else 0.46) * rr[hit] * (1.0 if not replica else 0.5))
        tx = pick(wide_cut.astype(np.float32)) > 0.5
        a = hit & tx
        inlay_rgb[a] = np.array(ink, np.float32)
        inlay_a[a] = 0.95
        pv = hit & pf & steel
        v[pv] = plate_v + (v[pv] - pal["mv"]) * 0.35 + dab[pv] * 0.2
        if variant == "collectors_edition":                 # gold laid into the scrollwork and the border
            gold = pick(gilt.astype(np.float32)) > 0.5
            a = hit & gold & steel
            inlay_rgb[a] = np.array((214, 160, 56), np.float32)
            inlay_a[a] = np.maximum(inlay_a[a], 0.8)
    # ---- worn raised edges: bright metal where two faces meet, in runs rather than all along
    N = k.N
    gx = ndimage.sobel(N[..., 0], 1) ** 2 + ndimage.sobel(N[..., 1], 1) ** 2 + ndimage.sobel(N[..., 2], 1) ** 2
    gy = ndimage.sobel(N[..., 0], 0) ** 2 + ndimage.sobel(N[..., 1], 0) ** 2 + ndimage.sobel(N[..., 2], 0) ** 2
    ge = gauss(np.sqrt(gx + gy), 0.8)
    edge = (ge > (np.percentile(ge[cover], 82))) & steel & ndimage.binary_erosion(cover, iterations=5)
    runs = smooth3(P, 0.045, seed + 83) > (0.40 if variant == "ranchers_companion" else 0.5 if not replica else 0.62)
    chips = blocks3(P, 0.006, seed + 84) > 0.35
    worn = edge & runs & chips
    v[worn] += 0.20 if variant != "ranchers_companion" else 0.26
    dirt = ndimage.binary_dilation(worn, iterations=2) & ~worn & steel
    v[dirt] -= 0.06
    if variant == "ranchers_companion":
        # scratches along the metal: fine, short, a few; rust blooms in the lowest places
        pass
    # ---- fine scratches in the metal (not on the cast replica, whose "wear" is its own set of identical chips)
    if not replica:
        ft_p = ft.Paint(k, seed)
        ft_p.v = v
        ft_p.wear({"frontier_standard": 40, "silver_presentation": 36, "ranchers_companion": 110, "collectors_edition": 26}[variant],
                  {"frontier_standard": 0.08, "silver_presentation": 0.07, "ranchers_companion": 0.12, "collectors_edition": 0.06}[variant], steel)
        v = ft_p.v
    else:
        for i in range(7):                                   # the same painted chip, set out at a fixed pitch
            x, z = -0.40 + i * 0.058, 0.118
            ci, ri, face = canvas_of(k, "front")
            near = (np.abs(P[..., 0] - x) < 0.006) & (np.abs(P[..., 2] - z) < 0.012) & steel & (np.abs(P[..., 2] - z - (P[..., 0] - x) * 0.7) < 0.003)
            v[near] += 0.28
        seam = np.abs(P[..., 1]) < 0.0045
        v[seam & steel] += 0.20                             # the mould's parting line all round
        v[seam & grip] += 0.30

    # ---- colour
    rgb = np.zeros((S, S, 3), np.float32)
    for i, name in enumerate(names):
        m = fin == i
        if m.any():
            rgb[m] = ramp(v[m], name)
    # ---- patina: in the recesses, along the edges, in a few patches
    pc = np.array(pal["patina"], np.float32)
    patch = smooth3(P, 0.05, seed + 91) + (blocks3(P, 0.008, seed + 92) - 0.5) * 0.25
    pat = np.zeros((S, S), np.float32)
    pat += rec_amt * 0.7
    pat += np.clip((patch - 0.62) * 4.0, 0, 1) * 0.55 * (1.0 if variant != "frontier_standard" else 0.4)
    pat *= (steel.astype(np.float32))
    lvl = pat * pal["pamt"] + dab * 0.35                 # dabbed, not contoured: the edge of a stain breaks up into pixels
    pat = np.where(lvl > 0.55, 0.9, np.where(lvl > 0.28, 0.45, 0.0)).astype(np.float32) * steel
    if variant == "collectors_edition":
        green = np.clip((smooth3(P, 0.03, seed + 93) - 0.6) * 5, 0, 1) * np.clip(rec_amt * 1.4, 0, 1) * steel
        rgb = rgb * (1 - green[..., None] * 0.55) + np.array((48, 84, 66), np.float32) * green[..., None] * 0.55
    rgb = rgb * (1 - pat[..., None]) + pc * pat[..., None] * (rgb.mean(-1, keepdims=True) / 110.0).clip(0.25, 1.1)
    if variant == "collectors_edition":
        # two-toned like an old brass-framed piece: the barrel has gone a coppery brown in long streaks, the frame stays bright
        barrel = steel & (P[..., 0] < -0.035) & (P[..., 2] > 0.075)
        streak = smooth3(np.stack([P[..., 0] / 0.12, P[..., 2] / 0.012, P[..., 1] / 0.03], -1), 1.0, seed + 95)
        a_ = np.clip(0.55 + (streak - 0.5) * 1.6, 0, 1) * barrel
        a_ = np.where(a_ + dab * 0.3 > 0.5, 0.85, 0.35) * barrel
        lum = (rgb.mean(-1, keepdims=True) / 150.0).clip(0.3, 1.3)
        rgb = rgb * (1 - a_[..., None]) + np.array((168, 98, 52), np.float32) * lum * a_[..., None]
    # grip wear: darker oil in the grain, bright where worn
    rgb = rgb * mul[..., None]
    rgb = rgb * (1 - inlay_a[..., None]) + inlay_rgb * inlay_a[..., None] * np.clip(0.55 + (v[..., None] - 0.4), 0.55, 1.15)
    # the escutcheon star on the Collector's grip, and the Rancher's brand and initials
    if variant in ("collectors_edition", "ranchers_companion"):
        rgb = _grip_marks(k, variant, rgb, grip)
    return rgb


# ---------------------------------------------------------------- the cylinder's own texture
# The game builds the drum itself (frontier_bench.gd, _cylinder_mesh): UVs run u = half a turn, mirrored (0 and 1 are the lands over the chambers,
# 1/6, 1/2 and 5/6 the middle of the flutes), v = along it, one end to the other. Light and shade of the shape come from the mesh; what is baked
# here is what a drum has on it: the engraved band and its borders, the bolt-stop notches, the turned shoulders, wear on the flute edges, patina.
CW, CH = 256, 256


def paint_cylinder(variant, match):
    pal = PALETTES[variant]
    rng = np.random.default_rng(SEEDS[variant] + 500)
    replica = variant == "western_replica"
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    u, vv = (xx + 0.5) / CW, (yy + 0.5) / CH
    cell = lambda c: np.kron(rng.random((CH // c + 1, CW // c + 1)).astype(np.float32), np.ones((c, c), np.float32))[:CH, :CW]
    dab = cell(3) - 0.5
    wide = gauss(rng.random((CH, CW)), 14) - 0.5
    wide /= max(float(np.abs(wide).max()), 1e-4)
    v = pal["mv"] + wide * 0.10 + dab * (0.025 if replica else 0.045)
    a = u * math.pi
    dd = np.abs(np.mod(a - math.pi / 6, math.pi / 3) - math.pi / 6)          # angle from the middle of the nearest flute
    flute = np.exp(-(dd / 0.2) ** 2)
    v -= flute * 0.07                                                        # a little dark in the bottom of each flute
    cut = np.zeros((CH, CW), bool)
    gilt = np.zeros((CH, CW), bool)
    im = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(im)
    rows = lambda r: int(r * CH)
    # turned shoulders and the borders of the band
    for r in (0.065, 0.10, 0.90, 0.935):
        d.line([(0, rows(r)), (CW, rows(r))], fill=255, width=1)
    if not replica:
        for r in (0.24, 0.76):
            d.line([(0, rows(r)), (CW, rows(r))], fill=255, width=1)
    ring_lines = np.asarray(im) > 100
    cut |= ring_lines
    if variant in ("collectors_edition", "silver_presentation", "frontier_standard"):
        gilt |= ring_lines
    # the engraved band: a vine running round, scrolls at its crests, leaves between (not on the standard's plain blued drum, and shallow on the replica)
    im = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(im)
    if variant in ("collectors_edition", "silver_presentation"):
        n_crest = 6
        pts = []
        for i in range(CW + 1):
            uu = i / CW
            pts.append((i, CH * (0.5 + 0.10 * math.sin(uu * n_crest * math.pi))))
        d.line(pts, fill=255, width=2)
        for k in range(n_crest):
            cx = CW * (k + 0.5) / n_crest
            cy = CH * (0.5 + (-1) ** k * 0.10)
            sg = 1 if k % 2 else -1
            spiral(d, cx, cy - sg * 10, 13, 1.7, sg, math.pi / 2 * sg, 2)
            leaf(d, cx + 6, cy + sg * 4, -0.4 * sg, 18, 5)
            leaf(d, cx - 6, cy + sg * 4, math.pi + 0.4 * sg, 18, 5)
        gilt_band = np.asarray(im) > 100
        cut |= gilt_band
        if variant == "collectors_edition":
            gilt |= gilt_band & (np.mod(xx + yy, 3) < 2)
    elif variant == "ranchers_companion":
        for _ in range(26):                                                 # a worn old drum: hand marks and a few scratches
            x0, y0 = rng.uniform(0, CW), rng.uniform(0.15 * CH, 0.85 * CH)
            ang = rng.uniform(0, math.pi)
            ll = rng.uniform(5, 18)
            d.line([(x0, y0), (x0 + ll * math.cos(ang), y0 + ll * math.sin(ang))], fill=255, width=1)
        cut |= np.asarray(im) > 100
    # the bolt-stop notches, one in each flute, a third of the way along
    notch = np.zeros((CH, CW), bool)
    for uc in (1 / 6, 1 / 2, 5 / 6):
        notch[int(CH * 0.13):int(CH * 0.20), int(CW * uc) - 7:int(CW * uc) + 7] = True
    # the mould's parting line on the replica, down the lands at the seam
    seam = np.zeros((CH, CW), bool)
    if replica:
        seam[:, :2] = True
        seam[:, CW - 2:] = True
        seam[:, int(CW / 2) - 1:int(CW / 2) + 1] = True
    depth = np.zeros((CH, CW), np.float32)
    depth[cut] = 0.8 if not replica else 0.35
    depth[notch] = 1.0
    depth = np.tile(depth, 1)
    sh, rec = relief(depth, 2.6 if not replica else 1.2, 0.85)
    v += sh * (0.26 if not replica else 0.12)
    # wear on the raised flute edges, in runs
    edge = (flute > 0.30) & (flute < 0.55)
    runs = gauss(rng.random((CH, CW)), 5) > 0.5
    worn = edge & runs & (cell(3) > 0.35)
    v[worn] += 0.20 if variant != "ranchers_companion" else 0.26
    v[seam] += 0.22
    rgb = np.zeros((CH, CW, 3), np.float32)
    rgb[:] = ramp(v, pal["metal"])
    pc = np.array(pal["patina"], np.float32)
    lvl = rec * 0.7 * pal["pamt"] + np.clip((gauss(rng.random((CH, CW)), 6) - 0.55) * 5, 0, 1) * 0.5 * pal["pamt"] + (cell(3) - 0.5) * 0.35
    pat = np.where(lvl > 0.55, 0.9, np.where(lvl > 0.28, 0.45, 0.0)).astype(np.float32)
    rgb = rgb * (1 - pat[..., None]) + pc * pat[..., None] * (rgb.mean(-1, keepdims=True) / 110.0).clip(0.25, 1.1)
    rgb *= (1 - 0.46 * rec * (1.0 if not replica else 0.5))[..., None]
    if variant == "collectors_edition":
        g = gilt & (rec > 0.3)
        rgb[g] = rgb[g] * 0.25 + np.array((214, 160, 56), np.float32) * 0.75
    # match the frame's own metal, so the drum and the flanks beside it are one piece of work
    mean = rgb.reshape(-1, 3).mean(0)
    rgb *= (match / np.maximum(mean, 1.0))[None, None, :] ** 0.8
    return rgb


def _mirror_each(m):
    """Mirror every piece of lettering about its own centre, so it reads the right way round on the other flank."""
    lab, n = ndimage.label(ndimage.binary_dilation(m, structure=np.ones((3, 40), bool)))
    out = np.zeros_like(m)
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        piece = (lab[sl] == i) & m[sl]
        out[sl] |= piece[:, ::-1]
    return np.fliplr(out)


def _grip_marks(k, variant, rgb, grip):
    L = ft.Layer()
    if variant == "collectors_edition":
        mk, s = place("star", 0.378, -0.155, width=0.045)
        col = np.array((226, 176, 66), np.float32)
        ci, ri, face = canvas_of(k, "front")
        m = (face > 0.3) & grip & mk[ri, ci]
        rgb[m] = col * np.clip(0.7 + (s[ri, ci][m, None] - 0.5) * 0.6, 0.5, 1.1)
        edge = mk & ~np.roll(mk, (3, 3), (0, 1))
        rgb[(face > 0.3) & grip & edge[ri, ci]] *= 0.55
    else:
        ci, ri, face = canvas_of(k, "front")
        brand = ft.text("R–C", 0.375, -0.150, 0.052, fit=0.11)
        bar = shape(lambda d, px: d.line([px(0.325, -0.186), px(0.43, -0.186)], fill=255, width=7))
        for i in range(5):
            bar |= shape(lambda d, px, i=i: d.line([px(0.30 + i * 0.016, -0.02), px(0.309 + i * 0.016, -0.048)], fill=255, width=4))
        m = brand | bar
        depth = gauss(m.astype(np.float32), 0.9)
        gy, gx = np.gradient(depth)
        sh = np.round(np.clip(-(gx * LIGHT[0] + gy * LIGHT[1]) * 3, -1, 1) * 2) / 2
        hit = (face > 0.3) & grip
        mm = m[ri, ci]
        rgb[hit & mm] *= 0.30
        lip = sh[ri, ci]
        rgb[hit & ~mm & (lip > 0.3)] *= 1.18
    return rgb


def masks_of(k):
    r, g, b = k.src[..., 0], k.src[..., 1], k.src[..., 2]
    sat = (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) / np.maximum(r, 0.02)
    grip = (k.x > 0.215) & (k.z < 0.07) & (r > g * 1.45) & (sat > 0.4)
    grip = (k.x > 0.2) & (k.z < 0.075) & ndimage.binary_opening(ndimage.binary_closing(grip, iterations=3), iterations=2)
    screw = (np.hypot(k.x - 0.351, k.z + 0.087) < 0.025) & (np.abs(k.y) > 0.02) & (k.x > 0.3)
    grip &= ~screw
    steel = ~grip & ~screw
    engraved = steel & (r - b > 0.045) & (k.lum > 0.17)           # the Meshy engraving, painted over (as before)
    engraved = ndimage.binary_dilation(engraved, iterations=2) & steel
    calm = ndimage.median_filter(np.where(engraved, np.median(k.lum[steel & k.cover]), k.lum), 5)
    k.lum = np.where(engraved, calm, k.lum)
    return steel, grip, screw


def main(only):
    k = Skin("revolver")
    masks = masks_of(k)
    out = os.path.join(ROOT, "assets", "frontier", "revolver")
    for variant in PALETTES:
        if only and variant not in only:
            continue
        rgb = paint_variant(k, variant, masks)
        match = np.median(rgb[masks[0] & k.cover], axis=0)
        cyl = paint_cylinder(variant, match)
        Image.fromarray(np.clip(cyl, 0, 255).astype(np.uint8), "RGB").quantize(64, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(os.path.join(out, "cyl_" + variant + ".png"), optimize=True)
        im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
        im.quantize(96, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(os.path.join(out, variant + ".png"), optimize=True)
        print("revolver", variant)


if __name__ == "__main__":
    main(sys.argv[1:])
