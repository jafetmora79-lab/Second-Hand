"""Paints the twenty variants of the revolver, canteen, sheriff's badge and flask (the buckle: buckle_textures.py).

Each variant is one 1024 px atlas, assets/frontier/<kind>/<variant>.png. Nothing is drawn in atlas space by hand: every
texel knows its point on the model and the way it faces (from art_src/frontier/geo/<kind>.npz, written by build_models.py),
so metal and leather are painted from the Meshy original's own light and shade, and lettering and emblems are laid straight
onto the front, back or underside. Positions are the model's coordinates as imported: x right, z up, front toward -y.
    python tools/frontier/frontier_textures.py [kind ...]
"""
import io, json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from buckle_textures import FINISH, hexc, ramp, art, horseshoe_art, FONT      # the same painted palettes and artwork

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
S = 1024                                                  # atlas and decal canvas size (a canvas spans 1.0 model unit)

FINISH.update({
    "blued": hexc("07080a", "15171c", "2a2d34", "484c54", "7c7f86"),
    "worn_steel": hexc("12100f", "2e2a27", "55504a", "85807a", "bcb6aa"),
    "pot_steel": hexc("17181a", "2a2c2f", "404346", "585b5e", "777a7c"),
    "walnut": hexc("160904", "30140a", "52250f", "7a3d1a", "a8622e"),
    "oak": hexc("241307", "472a12", "6e4721", "956736", "c09156"),
    "ivory": hexc("6a553a", "a89470", "d2c19c", "e9dcbc", "f8f0da"),
    "plastic": hexc("2a1206", "4c2410", "6e3818", "8c4c22", "b06c34"),
    "leather": hexc("190703", "3a1308", "63240e", "8c3d17", "bd652c"),
    "dark_leather": hexc("0d0603", "22110a", "3a1f11", "58321c", "80512f"),
    "olive": hexc("1b1c0e", "36381c", "55572f", "767646", "9c9a64"),
    "khaki": hexc("2c2513", "514524", "756538", "998652", "c0ad76"),
    "tan": hexc("3a2814", "684a26", "94703e", "b9955c", "dcbd84"),
    "vinyl": hexc("2c1208", "4c2410", "6e381a", "8c4e26", "ac6e40"),
    "green_paint": hexc("08130c", "142a1a", "23432a", "37603c", "58855a"),
    "red_paint": hexc("2c0804", "50120a", "781e12", "9c3020", "c25038"),
    "aluminium": hexc("2a2a28", "4e4e4a", "74736c", "98968c", "bebcb0"),
    "gold": hexc("3a2404", "7e560e", "c2901e", "e8bc3e", "ffe68a"),
    "thread": hexc("4a2c0c", "86561c", "bc8434", "dca854", "f4cc80"),
    "ink": hexc("050403", "100c08", "1e1710", "2e241a", "453628"),
})

# ---------------------------------------------------------------- the model, texel by texel

def meshy_atlas(kind):
    d = open(os.path.join(ROOT, "art_src", "frontier", "meshy", kind + "_texture.glb"), "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    start = 20 + jl + 8 + v.get("byteOffset", 0)
    im = Image.open(io.BytesIO(d[start:start + v["byteLength"]])).convert("RGB").resize((S, S), Image.LANCZOS)
    return np.asarray(im, np.float32) / 255.0

class Skin:
    def __init__(self, kind):
        d = np.load(os.path.join(ROOT, "art_src", "frontier", "geo", kind + ".npz"))
        self.P = np.zeros((S, S, 3), np.float32)
        self.N = np.zeros((S, S, 3), np.float32)
        self.part = np.full((S, S), -1, np.int32)
        for tri, uv, n, part in zip(d["P"], d["U"], d["N"], d["part"]):
            q = np.stack([uv[:, 0] * S, (1 - uv[:, 1]) * S], 1)
            x0, y0 = np.floor(q.min(0) - 1).astype(int).clip(0, S - 1)
            x1, y1 = np.ceil(q.max(0) + 1).astype(int).clip(1, S)
            if x1 <= x0 or y1 <= y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            a, b, c = q
            den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(den) < 1e-9:
                continue
            w0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / den
            w1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / den
            w2 = 1 - w0 - w1
            m = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
            if not m.any():
                continue
            pts = w0[..., None] * tri[0] + w1[..., None] * tri[1] + w2[..., None] * tri[2]
            ys, xs = np.nonzero(m)
            self.P[ys + y0, xs + x0] = pts[m]
            self.N[ys + y0, xs + x0] = n
            self.part[ys + y0, xs + x0] = part
        self.cover = self.part >= 0
        # pad every island outward, so mipmaps never pull in an empty texel
        idx = ndimage.distance_transform_edt(~self.cover, return_distances=False, return_indices=True)
        for name in ("P", "N", "part"):
            setattr(self, name, getattr(self, name)[idx[0], idx[1]])
        self.x, self.y, self.z = self.P[..., 0], self.P[..., 1], self.P[..., 2]
        self.src = meshy_atlas(kind) if kind != "sheriff_badge" else None
        if self.src is not None:
            self.src = self.src[idx[0], idx[1]]
            self.lum = self.src @ np.array([0.299, 0.587, 0.114], np.float32)

# ---------------------------------------------------------------- solid noise (no seams between islands)

def _hash(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 1274126177 + seed * 2246822519) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF).astype(np.float32) / 65535.0

def smooth3(P, cell, seed):
    q = P / cell
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * _hash(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz, seed)
    return out

def blocks3(P, cell, seed):
    """Painted dabs, like the Meshy atlases' own."""
    j = np.stack([smooth3(P, cell * 2, seed + k) for k in (1, 2, 3)], -1) - 0.5
    i = np.floor((P + j * cell * 1.5) / cell).astype(np.int64)
    return _hash(i[..., 0], i[..., 1], i[..., 2], seed)

class Paint:
    """One variant being painted: a tone and a finish per texel, turned into colour at the end."""
    def __init__(self, skin, seed):
        self.k = skin
        self.seed = seed
        P = skin.P
        self.grain = (blocks3(P, 0.012, seed) - 0.5) * 0.16 + (blocks3(P, 0.028, seed + 11) - 0.5) * 0.13 + (smooth3(P, 0.13, seed + 23) - 0.5) * 0.24
        self.v = np.full((S, S), 0.5, np.float32)
        self.fin = np.zeros((S, S), np.int16)
        self.names = ["silver"]
        self.mul = np.ones((S, S), np.float32)

    def finish(self, name):
        if name not in self.names:
            self.names.append(name)
        return self.names.index(name)

    def fill(self, where, finish, centre=0.55, grain=1.0, src=None, contrast=0.55):
        """A material. src: a mask-wide tone from the Meshy paint (0..1) mixed in, keeping its own wear and shading."""
        v = centre + self.grain * grain
        if src is not None:
            v = v + (src - 0.5) * contrast
        self.v[where] = v[where]
        self.fin[where] = self.finish(finish)

    def source(self, where):
        """The Meshy paint's tone inside `where`, stretched to 0..1."""
        lo, hi = np.percentile(self.k.lum[where & self.k.cover], [4, 96])
        return np.clip((self.k.lum - lo) / max(hi - lo, 1e-3), 0, 1)

    def wear(self, count, bright, where=None):
        """Fine scratches: thin slabs through space where they cross the surface."""
        r = np.random.default_rng(self.seed + 99)
        k = self.k
        if not hasattr(k, "tree"):                          # the covered texels' points, searchable (built once per model)
            k.at = np.nonzero(k.cover.ravel())[0]
            k.pts = k.P.reshape(-1, 3)[k.at]
            k.tree = cKDTree(k.pts)
        flat = self.v.reshape(-1)
        for _ in range(count):
            c = k.pts[r.integers(len(k.pts))]
            d = r.normal(size=3)
            d /= np.linalg.norm(d)
            e = r.normal(size=3)
            e -= d * (e @ d)
            e /= np.linalg.norm(e)
            length, amount = r.uniform(0.012, 0.05), bright * r.uniform(0.5, 1.0)
            near = np.array(k.tree.query_ball_point(c, length + 0.002), dtype=int)
            if not len(near):
                continue
            q = k.pts[near] - c
            hit = k.at[near[(np.abs(q @ d) < length) & (np.abs(q @ e) < 0.0016)]]
            if where is not None:
                hit = hit[where.reshape(-1)[hit]]
            flat[hit] += amount

    def decal(self, layer, view, where=None, facing=0.45):
        """Lays a flat drawing (Layer) on the model from the front, the back or underneath."""
        k = self.k
        if view == "front":
            col, row, face = k.x + 0.5, 0.5 - k.z, -k.N[..., 1]
        elif view == "back":
            col, row, face = 0.5 - k.x, 0.5 - k.z, k.N[..., 1]
        else:                                                           # underneath, the back of the piece at the top
            col, row, face = 0.5 - k.x, 0.5 - k.y, -k.N[..., 2]
        ci = np.clip((col * S).astype(int), 0, S - 1)
        ri = np.clip((row * S).astype(int), 0, S - 1)
        m = face > facing
        if where is not None:
            m &= where
        mul = layer.mul[ri, ci]
        self.mul[m] *= mul[m]
        fin = layer.fin[ri, ci]
        hit = m & (fin >= 0)
        for i, name in enumerate(layer.names):
            h = hit & (fin == i)
            if h.any():
                self.v[h] = (layer.v[ri, ci] + self.grain * 0.45)[h]
                self.fin[h] = self.finish(name)

    def image(self):
        rgb = np.zeros((S, S, 3), np.float32)
        for i, name in enumerate(self.names):
            m = self.fin == i
            if m.any():
                rgb[m] = ramp(self.v[m], name)
        return rgb * self.mul[..., None]

    def save(self, kind, variant, colours=96):
        out = os.path.join(ROOT, "assets", "frontier", kind)
        os.makedirs(out, exist_ok=True)
        im = Image.fromarray(np.clip(self.image(), 0, 255).astype(np.uint8), "RGB")
        im.quantize(colours, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(os.path.join(out, variant + ".png"), optimize=True)
        print(kind, variant)

# ---------------------------------------------------------------- flat drawings

def to_px(x, z):
    return ((x + 0.5) * S, (0.5 - z) * S)

class Layer:
    """A drawing seen straight on, 1.0 model unit across, its centre the model's origin. Positions in model units."""
    def __init__(self):
        self.v = np.zeros((S, S), np.float32)
        self.fin = np.full((S, S), -1, np.int8)
        self.mul = np.ones((S, S), np.float32)
        self.names = []

    def _put(self, m, finish, v):
        if finish not in self.names:
            self.names.append(finish)
        self.fin[m] = self.names.index(finish)
        self.v[m] = v[m] if isinstance(v, np.ndarray) else v

    def paint(self, mask, finish, tone=0.45, shade=None):
        self._put(mask, finish, tone if shade is None else tone + (shade - 0.5) * 0.4)

    def engrave(self, mask, finish, tone=0.12, shade=None):
        lip = np.roll(mask, (3, 2), (0, 1)) & ~mask
        top = mask & ~np.roll(mask, (3, 2), (0, 1))
        self._put(mask, finish, tone if shade is None else tone + (shade - 0.5) * 0.25)
        self._put(top, finish, max(tone - 0.12, 0.02))
        self._put(lip, finish, 0.92)

    def emboss(self, mask, finish, tone=0.74, shade=None):
        shadow = (np.roll(mask, (6, 4), (0, 1)) | np.roll(mask, (3, 3), (0, 1))) & ~mask
        self.mul[shadow] *= 0.5
        self._put(ndimage.binary_dilation(mask, iterations=2) & ~mask, finish, 0.1)
        v = np.full((S, S), tone, np.float32) if shade is None else tone + (shade - 0.5) * 0.5
        self._put(mask, finish, v)
        self._put(mask & ~np.roll(mask, (3, 3), (0, 1)), finish, np.clip(v + 0.22, 0, 1))
        self._put(mask & ~np.roll(mask, (-3, -3), (0, 1)), finish, np.clip(v - 0.3, 0, 1))

def place(name, x, z, width=None, height=None, mirror=False, flip=False, angle=0.0):
    """A decoration (art file or picture) centred at (x, z): its mask and shading on a full canvas."""
    im = art(name) if isinstance(name, str) else name
    if width is None:
        width = im.width * height / im.height
    if height is None:
        height = im.height * width / im.width
    im = im.resize((max(1, round(width * S)), max(1, round(height * S))), Image.LANCZOS)
    if mirror:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if flip:
        im = im.transpose(Image.FLIP_TOP_BOTTOM)
    if angle:
        im = im.rotate(angle, Image.BICUBIC, expand=True)
    sheet = Image.new("RGBA", (S, S), (128, 128, 128, 0))
    px, pz = to_px(x, z)
    sheet.paste(im, (round(px - im.width / 2), round(pz - im.height / 2)))
    a = np.asarray(sheet, np.float32) / 255.0
    return a[..., 3] > 0.45, a[..., 0]

def text(s, x, z, h, track=0.002, arc=0.0, fit=None):
    """Lettering as a mask; h: the font size in model units; arc: bent on a circle of that radius (positive: middle high)."""
    size = max(8, round(h * S))
    f = ImageFont.truetype(FONT, size)
    tr = track * S
    widths = [f.getlength(c) + tr for c in s]
    total = sum(widths) - tr
    if fit is not None and total > fit * S:
        return text(s, x, z, h * fit * S / total, track * fit * S / total, arc, None)
    cx, cz = to_px(x, z)
    sheet = Image.new("L", (S, S), 0)
    at = -total / 2
    for c, w in zip(s, widths):
        mid = at + (w - tr) / 2
        g = Image.new("L", (size * 3, size * 3), 0)
        ImageDraw.Draw(g).text((size * 1.5, size * 1.5), c, font=f, fill=255, anchor="mm")
        px, py, ang = cx + mid, cz, 0.0
        if arc:
            R = arc * S
            t = mid / abs(R)
            px = cx + abs(R) * math.sin(t)
            py = cz + R * (1 - math.cos(t))
            ang = -math.degrees(t) * (1 if arc > 0 else -1)
        sheet.paste(255, (round(px - size * 1.5), round(py - size * 1.5)), g.rotate(ang, Image.BICUBIC))
        at += w
    return np.asarray(sheet) > 105

def shape(draw):
    """A mask drawn with PIL in model units: draw(d, px) where px(x, z) gives canvas points."""
    im = Image.new("L", (S, S), 0)
    draw(ImageDraw.Draw(im), to_px)
    return np.asarray(im) > 120

def ellipse(x, z, rx, rz, width=None):
    def d(dr, px):
        a, b = px(x - rx, z + rz), px(x + rx, z - rz)
        if width is None:
            dr.ellipse([a, b], fill=255)
        else:
            dr.ellipse([a, b], outline=255, width=max(1, round(width * S)))
    return shape(d)

def dashes(x, z, rx, rz, n, width, jitter=0.0, seed=0, box=False):
    """Stitches round an oval (or a rounded rectangle)."""
    r = np.random.default_rng(seed)
    def d(dr, px):
        for k in range(n):
            pts = []
            for t in (k / n, (k + 0.55) / n):
                a = 2 * math.pi * t
                cx, cz = math.cos(a), math.sin(a)
                if box:
                    cx, cz = np.sign(cx) * abs(cx) ** 0.3, np.sign(cz) * abs(cz) ** 0.3
                pts.append(px(x + rx * cx + r.uniform(-jitter, jitter), z + rz * cz + r.uniform(-jitter, jitter)))
            dr.line(pts, fill=255, width=max(1, round(width * S)))
    return shape(d)

def stamp(lines, view, finish, h=0.045, x=0.0, z=0.0, gap=0.062, struck=True, crooked=0.0, fit=0.46):
    """A maker's stamp: a layer to lay on the back or underneath."""
    L = Layer()
    top = z + gap * (len(lines) - 1) / 2
    for i, s in enumerate(lines):
        m = text(s, x + crooked * (i - 0.5) * 0.5, top - i * gap, h, fit=fit)
        if crooked:
            m = np.roll(m, int(crooked * 300 * (i % 2)), 0)
        if struck:
            L.engrave(m, finish, 0.08)
        else:
            L.emboss(m, finish, 0.82)
    return L

# ---------------------------------------------------------------- the revolver

def revolver():
    k = Skin("revolver")
    r, g, b = k.src[..., 0], k.src[..., 1], k.src[..., 2]
    sat = (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) / np.maximum(r, 0.02)
    grip = (k.x > 0.215) & (k.z < 0.07) & (r > g * 1.45) & (sat > 0.4)
    grip = (k.x > 0.2) & (k.z < 0.075) & ndimage.binary_opening(ndimage.binary_closing(grip, iterations=3), iterations=2)
    screw = (np.hypot(k.x - 0.351, k.z + 0.087) < 0.025) & (np.abs(k.y) > 0.02) & (k.x > 0.3)
    grip &= ~screw
    steel = ~grip & ~screw
    # the Meshy engraving (warm tan lines on the steel) painted over, so each variant carries only its own decoration
    engraved = steel & (r - b > 0.045) & (k.lum > 0.17)
    engraved = ndimage.binary_dilation(engraved, iterations=2) & steel
    calm = ndimage.median_filter(np.where(engraved, np.median(k.lum[steel & k.cover]), k.lum), 5)
    k.lum = np.where(engraved, calm, k.lum)
    S_steel, S_grip = None, None

    LOOKS = {   # steel finish, tone, grip finish, tone, screw finish
        "frontier_standard": ("blued", 0.50, "walnut", 0.50, "brass"),
        "silver_presentation": ("silver", 0.60, "walnut", 0.34, "silver"),
        "ranchers_companion": ("worn_steel", 0.50, "oak", 0.50, "old_silver"),
        "collectors_edition": ("blued", 0.36, "ivory", 0.66, "gold"),
        "western_replica": ("pot_steel", 0.56, "plastic", 0.55, "pot_paint"),
    }
    for n, (variant, (sf, sv, gf, gv, scf)) in enumerate(LOOKS.items()):
        p = Paint(k, 400 + n)
        replica = variant == "western_replica"
        S_steel, S_grip = p.source(steel), p.source(grip)
        p.fill(steel, sf, sv, 0.25 if replica else 0.5, S_steel, 0.2 if replica else 0.42)
        p.fill(grip, gf, gv, 0.2 if replica else 0.55, S_grip, 0.2 if replica else 0.55)
        p.fill(screw, scf, 0.55, 0.6, p.source(screw), 0.6)
        if replica:                                           # "grain" printed in dead straight, evenly spaced lines
            lines = grip & (np.mod(k.z + k.x * 0.35, 0.022) < 0.005)
            p.v[lines] -= 0.18
            seam = (np.abs(k.y) < 0.0045)
            p.v[seam] += 0.42                                 # the mould's parting line all round
        if variant == "ranchers_companion":
            rubbed = steel & (smooth3(k.P, 0.07, 5) > 0.66)
            p.v[rubbed] += 0.2
            p.wear(240, 0.28)
        elif replica:
            L = Layer()                                       # identical painted "wear", set out in a row
            for i in range(6):
                L.paint(shape(lambda d, px, i=i: d.line([px(-0.40 + i * 0.062, 0.176), px(-0.375 + i * 0.062, 0.14)], fill=255, width=5)), "aluminium", 0.9)
            p.decal(L, "front", steel)
        else:
            p.wear(60, 0.14)

        L = Layer()
        maker = {"collectors_edition": "WHITMORE  1 OF 100", "western_replica": "WHITMOOR ARMS CO.",
                 "ranchers_companion": "WHITMORE ARMS CO.", "silver_presentation": "WHITMORE ARMS CO."}.get(variant, "WHITMORE ARMS HARTFORD")
        serial = {"frontier_standard": "4127", "silver_presentation": "2208", "ranchers_companion": "7731", "collectors_edition": "0042", "western_replica": "0000"}[variant]
        flat_tone = {"frontier_standard": 0.30, "silver_presentation": 0.78, "ranchers_companion": 0.66, "collectors_edition": 0.18, "western_replica": 0.34}[variant]
        ink_f, ink_v = {"frontier_standard": ("silver", 0.72), "silver_presentation": ("ink", 0.2), "ranchers_companion": ("ink", 0.2),
                        "collectors_edition": ("gold", 0.82), "western_replica": ("silver", 0.95)}[variant]
        for x0, x1, z0, z1 in [(-0.425, -0.045, 0.138, 0.178), (0.128, 0.228, 0.058, 0.094)]:   # polished flats for the stamps
            L.paint(shape(lambda d, px: d.rectangle([px(x0, z1), px(x1, z0)], fill=255)), sf, flat_tone)
        L.paint(text(maker, -0.235, 0.158, 0.040, track=0.003, fit=0.36), ink_f, ink_v)
        L.paint(text(serial, 0.178, 0.076, 0.034, track=0.003, fit=0.09), ink_f, ink_v)
        if variant in ("silver_presentation", "collectors_edition"):
            put = (lambda mk, s: L.engrave(mk, sf, 0.12, s)) if variant == "silver_presentation" else (lambda mk, s: L.paint(mk, "gold", 0.66, s))
            for name, x, z, w, mir, flip, ang in [("flourish", 0.185, 0.13, 0.075, False, False, 0), ("scroll_top", 0.055, 0.037, 0.13, False, False, 0),
                    ("flourish", 0.245, 0.028, 0.06, True, True, 25)]:
                mk, s = place(name, x, z, width=w, mirror=mir, flip=flip, angle=ang)
                put(mk, s)
        p.decal(L, "front", steel, 0.3)
        if variant == "ranchers_companion":                   # a brand burned into the grip, and the owner's initials
            G = Layer()
            G.engrave(text("R–C", 0.375, -0.150, 0.052, fit=0.11), "oak", 0.04)
            G.engrave(shape(lambda d, px: d.line([px(0.325, -0.186), px(0.43, -0.186)], fill=255, width=7)), "oak", 0.04)
            for i in range(5):
                G.engrave(shape(lambda d, px, i=i: d.line([px(0.30 + i * 0.016, -0.02), px(0.309 + i * 0.016, -0.048)], fill=255, width=4)), "oak", 0.05)
            p.decal(G, "front", grip)
        if variant == "collectors_edition":
            G = Layer()
            mk, s = place("star", 0.378, -0.155, width=0.045)
            G.paint(mk, "gold", 0.66, s)
            p.decal(G, "front", grip)
        p.save("revolver", variant)

# ---------------------------------------------------------------- the canteen

def canteen():
    k = Skin("canteen")
    r, g, b = k.src[..., 0], k.src[..., 1], k.src[..., 2]
    sat = (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) / np.maximum(r, 0.02)
    leather = (r > g * 1.38) & (sat > 0.45)
    leather = ndimage.median_filter(leather.astype(np.uint8), 7).astype(bool)
    brass = (~leather) & (sat > 0.42) & (k.lum > 0.2) & (g > r * 0.6)
    brass = ndimage.binary_opening(brass, iterations=1)
    cap = (k.z > 0.33) & (np.abs(k.x) < 0.14)
    leather &= ~cap
    brass &= ~cap
    foot = (k.z < -0.40) & ((k.x / 0.17) ** 2 + (k.y / 0.16) ** 2 < 1.0) & (k.N[..., 2] < -0.6)
    leather &= ~foot
    brass &= ~foot
    metal = ~leather & ~brass
    PX, PZ = 0.03, -0.11                                     # the front and back panels' middle
    dist = np.hypot(k.x - PX, k.z - PZ)
    panel = leather & (np.abs(k.y) > 0.10) & (dist < 0.285)
    inner = (np.abs(k.y) > 0.10) & (dist < 0.232)            # the painted tree emblem lived here
    panel |= inner & (np.abs(k.y) > 0.17) & (k.part == 0)
    strap = leather & ~panel
    mouth = (k.y < 0)

    def stitches(p, f, tone, jitter=0.0):
        for view in ("front", "back"):
            L = Layer()
            L.paint(dashes(PX if view == "front" else -PX, PZ, 0.252, 0.252, 58, 0.007, jitter, 3), f, tone)
            p.decal(L, view, panel, 0.2)

    LOOKS = {  # panel finish, tone, strap finish, tone, metal finish, tone
        "military_surplus": ("olive", 0.52, "khaki", 0.50, "aluminium", 0.42),
        "ranchers_canteen": ("leather", 0.46, "leather", 0.40, "old_silver", 0.34),
        "mountain_expedition": ("tan", 0.56, "dark_leather", 0.55, "aluminium", 0.36),
        "copper_traveler": ("copper", 0.58, "dark_leather", 0.46, "copper", 0.44),
        "tourist_reproduction": ("vinyl", 0.58, "vinyl", 0.44, "pot_paint", 0.50),
    }
    for n, (variant, (pf, pv, sf, sv, mf, mv)) in enumerate(LOOKS.items()):
        p = Paint(k, 500 + n)
        cheap = variant == "tourist_reproduction"
        # (the foot was a deep hollow in the Meshy model, its paint shaded black inside: underneath, one even tone instead)
        under = (k.z < -0.38) & ((k.x / 0.22) ** 2 + (k.y / 0.21) ** 2 < 1.0)
        p.fill(metal, mf, mv, 0.2 if cheap else 0.8, np.where(under, 0.62, p.source(metal)), 0.2 if cheap else 0.6)
        p.fill(brass, "pot_paint" if cheap else "brass", 0.5, 0.5, p.source(brass), 0.5)
        p.fill(strap, sf, sv, 0.2 if cheap else 0.7, p.source(strap), 0.15 if cheap else 0.55)
        # the panel: new paint inside the stitching, the Meshy leather's own shading outside it
        src = np.where(inner, 0.5 + (smooth3(k.P, 0.09, 31) - 0.5) * 0.6, p.source(panel))
        p.fill(panel, pf, pv, 0.2 if cheap else 0.75, src, 0.15 if cheap else 0.42)
        if variant in ("military_surplus", "mountain_expedition"):
            cloth = panel | (strap if variant == "military_surplus" else np.zeros_like(panel))
            c = 0.0085
            a = np.floor((k.x + k.y * 0.6) / c).astype(int) + np.floor((k.z + k.y * 0.3) / c).astype(int)
            p.v[cloth] += np.where(a % 2 == 0, 0.065, -0.065)[cloth]
        if variant == "military_surplus":
            stitches(p, "khaki", 0.82)
            L = Layer()
            L.paint(text("U.S.", PX, -0.095, 0.15, fit=0.34), "ink", 0.35)
            L.paint(text("1917 PATTERN", PX, -0.205, 0.036, fit=0.28), "ink", 0.35)
            L.mul[:] = 1
            p.decal(L, "front", panel)
            p.decal(stamp(["TARBELL MFG. CO.", "1918"], "back", "olive", 0.05, -PX, PZ, 0.075, fit=0.38), "back", panel)
            p.wear(70, 0.16, metal)
        elif variant == "ranchers_canteen":
            stitches(p, "thread", 0.55)
            L = Layer()                                      # the Rocking R brand, burned in
            brand = ellipse(PX, -0.095, 0.16, 0.16, 0.016)
            brand |= text("R", PX, -0.075, 0.17)
            brand |= shape(lambda d, px: d.arc([px(PX - 0.10, -0.085), px(PX + 0.10, -0.228)], 20, 160, fill=255, width=17))
            L.engrave(brand, "leather", 0.03)
            p.decal(L, "front", panel)
            p.decal(stamp(["OAKES SADDLERY", "SHERIDAN WYO."], "back", "leather", 0.042, -PX, PZ, 0.07, fit=0.36), "back", panel)
            p.wear(90, 0.18, leather)
        elif variant == "mountain_expedition":
            stitches(p, "dark_leather", 0.35)
            L = Layer()
            L.paint(ellipse(PX, -0.10, 0.185, 0.165), "green_paint", 0.5)
            L.paint(ellipse(PX, -0.10, 0.185, 0.165, 0.014), "thread", 0.8)
            mk, s = place("mountains", PX, -0.055, width=0.30)
            L.paint(mk, "ivory", 0.7, s)
            for dx, w, mir in [(-0.085, 0.12, False), (0.09, 0.11, True)]:
                mk, s = place("pines", PX + dx, -0.155, width=w, mirror=mir)
                L.paint(mk, "ink", 0.35, s)
            p.decal(L, "front", panel)
            p.decal(stamp(["SUMMIT OUTFITTERS", "1928"], "back", "tan", 0.042, -PX, PZ, 0.072, fit=0.37), "back", panel)
            p.wear(50, 0.14)
        elif variant == "copper_traveler":
            green = (smooth3(k.P, 0.05, 61) + 0.4 * blocks3(k.P, 0.012, 62) > 0.98) & (metal | panel) & (dist > 0.19)
            L = Layer()
            L.engrave(ellipse(PX, PZ, 0.205, 0.205, 0.008) | ellipse(PX, PZ, 0.185, 0.185, 0.004), "copper", 0.12)
            L.engrave(text("E.M.W.", PX, -0.105, 0.085, fit=0.29), "copper", 0.08)
            mk, s = place("star", PX, 0.015, width=0.06)
            L.engrave(mk, "copper", 0.12, s)
            for mir, dx in [(False, -0.075), (True, 0.075)]:
                mk, s = place("flourish", PX + dx, -0.20, width=0.11, mirror=mir)
                L.engrave(mk, "copper", 0.12, s)
            p.decal(L, "front", panel)
            p.decal(stamp(["J. ORTEGA", "HAND WROUGHT", "1922"], "back", "copper", 0.042, -PX, PZ, 0.064, fit=0.34), "back", panel)
            p.fill(green, "green_paint", 0.85, 0.8)
            p.wear(90, 0.2, metal | panel)
        else:
            stitches(p, "ivory", 0.55, 0.008)                # "stitching" painted on, wandering
            scene = art("scene_mountain_horse")
            small = scene.getchannel("A").resize((110, round(110 * scene.height / scene.width)), Image.BILINEAR)
            flat = Image.merge("RGBA", [Image.new("L", small.size, 128)] * 3 + [small.point(lambda a: 255 if a > 90 else 0)])
            L = Layer()
            ghost, _ = place(flat, PX + 0.012, -0.112, width=0.38)
            L.paint(ghost, "red_paint", 0.6)
            mk, _ = place(flat, PX, -0.10, width=0.38)
            L.paint(mk, "ink", 0.7)
            L.paint(text("OLD WEST", PX + 0.01, 0.02, 0.05, fit=0.28), "ink", 0.7)
            p.decal(L, "front", panel)
            p.decal(stamp(["FRONTIER DAYS", "GENUINE LEATHUR"], "back", "vinyl", 0.045, -PX, PZ, 0.075, struck=False, crooked=0.05, fit=0.37), "back", panel)
            spots = (np.hypot(np.mod(k.x, 0.19) - 0.095, np.mod(k.z, 0.17) - 0.085) < 0.026)
            p.mul[spots & (leather | metal)] *= 0.76         # "age" sponged on in identical round spots
            p.v[(np.abs(k.y - 0.0) < 0.004) & metal] += 0.22    # the mould seam
        p.save("canteen", variant)

# ---------------------------------------------------------------- the flask

def flask():
    k = Skin("flask")
    emblem = k.part == 100
    top = (k.z > 0.285) & ~emblem                            # neck, cap and keeper
    band = (k.z < 0.207) & (k.z > -0.39) & ~emblem & ~top
    metal = ~band & ~emblem & ~top
    stitch_zone = band & ((np.abs(k.z - 0.172) < 0.016) | (np.abs(k.z + 0.352) < 0.016))
    thread = stitch_zone & (k.lum > 0.2)
    PZ = -0.09
    LOOKS = {  # wrap finish, tone, metal finish, tone, top finish
        "longhorn_leather": ("leather", 0.40, "old_silver", 0.42, "old_silver"),
        "silver_gentleman": ("silver", 0.62, "silver", 0.52, "silver"),
        "mountain_hunter": ("dark_leather", 0.46, "brass", 0.30, "brass"),
        "copper_traveler": ("copper", 0.56, "copper", 0.44, "copper"),
        "tourist_replica": ("vinyl", 0.55, "pot_paint", 0.55, "pot_paint"),
    }
    for n, (variant, (wf, wv, mf, mv, tf)) in enumerate(LOOKS.items()):
        p = Paint(k, 600 + n)
        cheap = variant == "tourist_replica"
        hide = variant in ("longhorn_leather", "mountain_hunter", "tourist_replica")
        p.fill(metal, mf, mv, 0.2 if cheap else 0.8, p.source(metal), 0.2 if cheap else 0.6)
        p.fill(top, tf, mv, 0.2 if cheap else 0.8, p.source(top), 0.2 if cheap else 0.6)
        # the wrap: the Meshy shading, without the painted shadows the removed relief left behind
        calm = 0.5 + (smooth3(k.P, 0.1, 41) - 0.5) * 0.7
        p.fill(band, wf, wv, 0.2 if cheap else (0.9 if hide else 0.7), calm, 0.1 if cheap else 0.35)
        p.fill(emblem, "leather", 0.66, 0.5, p.source(emblem) if emblem.any() else None, 0.6)
        if hide and not cheap:
            p.fill(thread, "thread", 0.55, 0.5)
            p.wear(80, 0.18, band)
        elif not hide:
            for z in (0.175, -0.356):
                p.v[band & (np.abs(k.z - z) < 0.006)] = 0.1
                p.v[band & (np.abs(k.z - z + 0.011) < 0.004)] = 0.92
            p.wear(80, 0.18)
        L = Layer()
        if variant == "silver_gentleman":
            L.engrave(ellipse(0, PZ, 0.185, 0.17, 0.007) | ellipse(0, PZ, 0.165, 0.15, 0.004), wf, 0.12)
            L.engrave(text("J.W.C.", 0, PZ - 0.005, 0.1, fit=0.27), wf, 0.06)
            for dx, mir in [(-0.245, False), (0.245, True)]:
                mk, s = place("flourish", dx, PZ, width=0.10, mirror=mir)
                L.engrave(mk, wf, 0.12, s)
            for z, flip in [(0.115, False), (-0.295, True)]:
                for dx, mir in [(-0.08, False), (0.08, True)]:
                    mk, s = place("scroll_top", dx, z, width=0.14, mirror=mir, flip=flip)
                    L.engrave(mk, wf, 0.12, s)
            p.decal(L, "front", band)
        elif variant == "mountain_hunter":
            if art("elk") is not None:
                im = art("elk")
                mk, s = place(im, 0, -0.075, width=min(0.40, 0.30 * im.width / im.height))
                L.emboss(mk, "leather", 0.62, s)
                mk, s = place("mountains", 0, -0.285, width=0.40)
                L.engrave(mk, wf, 0.08, s)
            else:                                             # until the elk is supplied: the high country alone
                mk, s = place("mountains", 0, 0.025, width=0.46)
                L.emboss(mk, "leather", 0.58, s)
                for dx, mir, w in [(-0.15, False, 0.2), (0.15, True, 0.2)]:
                    mk, s = place("pines", dx, -0.18, width=w, mirror=mir)
                    L.emboss(mk, "leather", 0.52, s)
                mk, s = place("star", 0, -0.215, width=0.07)
                L.emboss(mk, "brass", 0.66, s)
            p.decal(L, "front", band)
        elif variant == "copper_traveler":
            for i in range(6):
                x = -0.25 + i * 0.1
                for z, flip in [(0.12, False), (-0.30, True)]:
                    mk, s = place("flourish", x, z, width=0.075, mirror=i % 2 == 1, flip=flip)
                    L.engrave(mk, wf, 0.12, s)
            L.engrave(dashes(0, PZ, 0.27, 0.155, 66, 0.009, box=True), wf, 0.15)
            mk, s = place("star", 0, PZ, width=0.11)
            L.engrave(mk, wf, 0.14, s)
            p.decal(L, "front", band)
            green = (smooth3(k.P, 0.05, 71) + 0.4 * blocks3(k.P, 0.012, 72) > 1.0) & (band | metal) & (np.abs(k.x) > 0.24)
            p.fill(green, "green_paint", 0.85, 0.8)
        elif cheap:
            skull = art("longhorn")
            small = skull.getchannel("A").resize((96, round(96 * skull.height / skull.width)), Image.BILINEAR)
            flat = Image.merge("RGBA", [Image.new("L", small.size, 128)] * 3 + [small.point(lambda a: 255 if a > 100 else 0)])
            ghost, _ = place(flat, 0.022, PZ + 0.018, width=0.44, angle=-5)
            L.paint(ghost, "red_paint", 0.6)
            mk, _ = place(flat, 0.006, PZ + 0.03, width=0.44, angle=-5)
            L.paint(mk, "ivory", 0.55)
            for z in (0.172, -0.352):                         # the "stitching": paint
                L.paint(shape(lambda d, px, z=z: [d.line([px(x, z), px(x + 0.026, z + 0.007 * math.sin(x * 40))], fill=255, width=8) for x in np.arange(-0.31, 0.30, 0.05)]), "ivory", 0.62)
            p.decal(L, "front", band)
            p.decal(L, "back", stitch_zone, 0.2)
            p.v[(np.abs(k.y) < 0.004) & (np.abs(k.x) > 0.25)] += 0.24       # the mould seam down both sides
        elif variant == "longhorn_leather":
            pass                                              # its decoration is the Meshy relief itself
        base = {"longhorn_leather": ["OAKES SADDLERY", "SHERIDAN WYO."], "silver_gentleman": ["HALE & CROW", "STERLING"],
                "mountain_hunter": ["SUMMIT OUTFITTERS", "1931"], "copper_traveler": ["J. ORTEGA", "1924"],
                "tourist_replica": ["GENUNE LEATHER", "JAPAN"]}[variant]
        p.decal(stamp(base, "bottom", mf, 0.05, 0.0, 0.0, 0.065, struck=not cheap, crooked=0.05 if cheap else 0.0, fit=0.42), "bottom", metal, 0.7)
        p.save("flask", variant)

# ---------------------------------------------------------------- the sheriff's badge

def sheriff_badge():
    k = Skin("sheriff_badge")
    plate = (np.abs(k.N[..., 1]) > 0.9) & (np.hypot(k.x, k.z) < 0.40)
    tips = [(0.425 * math.cos(math.radians(90 + 60 * i)), 0.425 * math.sin(math.radians(90 + 60 * i))) for i in range(6)]
    ball = np.logical_or.reduce([np.hypot(k.x - tx, k.z - tz) < 0.07 for tx, tz in tips])

    def border(L, f, shrink):
        def d(dr, px):
            pts = []
            for i in range(13):
                a = 90 + 30 * i
                r = (0.425 if i % 2 == 0 else (0.275 if a % 180 == 0 else 0.255)) * (1 - shrink)
                pts.append(px(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
            dr.line(pts, fill=255, width=6, joint="curve")
        L.engrave(shape(d), f, 0.14)

    LOOKS = {"county_sheriff": ("silver", 0.58), "deputy_sheriff": ("brass", 0.58), "frontier_marshal": ("old_silver", 0.36),
             "commemorative": ("gold", 0.60), "souvenir_replica": ("pot_paint", 0.66)}
    for n, (variant, (f, v)) in enumerate(LOOKS.items()):
        p = Paint(k, 700 + n)
        cheap = variant == "souvenir_replica"
        p.fill(np.ones_like(plate), f, v, 0.22 if cheap else 0.8)
        edge = ~plate & ~ball
        p.v[edge] -= 0.1
        p.v[plate] += (0.13 * np.clip(1 - np.hypot(k.x, k.z) / 0.3, 0, 1) - 0.04)[plate]
        if not cheap:
            grime = (smooth3(k.P, 0.045, 81) > 0.62)
            p.v[edge & grime] -= 0.16
            p.wear(70, 0.18)
        L = Layer()
        ink = (lambda m: L.engrave(m, f, 0.05)) if not cheap else (lambda m: L.paint(m, "ink", 0.6))
        if variant == "county_sheriff":
            border(L, f, 0.16)
            ink(text("LARKIN COUNTY", 0, 0.115, 0.052, arc=0.30, fit=0.32))
            L.emboss(text("SHERIFF", 0, 0.005, 0.095, fit=0.37), f, 0.2)
            ink(text("MONTANA", 0, -0.095, 0.045, arc=-0.30, fit=0.25))
            for z in (0.24, -0.24):
                mk, s = place("star", 0, z, width=0.065)
                L.emboss(mk, f, 0.74, s)
        elif variant == "deputy_sheriff":
            border(L, f, 0.16)
            ink(text("LARKIN CO.", 0, 0.12, 0.042, arc=0.30, fit=0.24))
            L.emboss(text("DEPUTY", 0, 0.042, 0.09, fit=0.35), f, 0.2)
            ink(text("SHERIFF", 0, -0.058, 0.065, fit=0.30))
            mk, s = place("scroll_top", -0.055, -0.135, width=0.10)
            L.engrave(mk, f, 0.14, s)
            mk, s = place("scroll_top", 0.055, -0.135, width=0.10, mirror=True)
            L.engrave(mk, f, 0.14, s)
            mk, s = place("star", 0, 0.24, width=0.06)
            L.engrave(mk, f, 0.14, s)
        elif variant == "frontier_marshal":
            L.engrave(ellipse(0, 0, 0.218, 0.218, 0.01), f, 0.06)
            ink(text("TERRITORY", 0, 0.14, 0.045, arc=0.19, fit=0.26))
            mk, s = place("star", 0, 0.055, width=0.095)
            L.emboss(mk, "silver", 0.72, s)
            L.emboss(text("MARSHAL", 0, -0.05, 0.082, fit=0.36), "silver", 0.66)
            ink(text("OF MONTANA", 0, -0.14, 0.036, arc=-0.19, fit=0.24))
            for z in (0.285, -0.285):
                mk, s = place("star", 0, z, width=0.045)
                L.emboss(mk, "silver", 0.6, s)
        elif variant == "commemorative":
            border(L, f, 0.15)
            border(L, f, 0.21)
            ink(text("PEACE OFFICERS", 0, 0.115, 0.04, arc=0.27, fit=0.28))
            L.emboss(text("JUBILEE", 0, 0.018, 0.085, fit=0.34), f, 0.82)
            ink(text("1876–1926", 0, -0.08, 0.05, fit=0.27))
            for z in (0.235, -0.215):
                mk, s = place("star", 0, z, width=0.075)
                L.emboss(mk, f, 0.82, s)
            for dx, mir in [(-0.055, False), (0.055, True)]:
                mk, s = place("scroll_top", dx, -0.14, width=0.095, mirror=mir, flip=True)
                L.engrave(mk, f, 0.18, s)
        else:                                                 # printed lettering, a little crooked, on flat gilt
            ink(text("STATE OF MONTANA", 0.006, 0.108, 0.044, arc=0.34, fit=0.33))
            m = text("SHERIFF", 0.01, 0.0, 0.095, fit=0.37)
            L.paint(np.roll(m, (5, 6), (0, 1)), "red_paint", 0.6)
            L.paint(m, "ink", 0.6)
            ink(text("EST. 1875", -0.008, -0.095, 0.046, fit=0.24))
            border(L, "zinc", 0.12)
        p.decal(L, "front", plate)
        back = {"county_sheriff": ["PARRISH STAMP CO.", "DENVER"], "deputy_sheriff": ["PARRISH STAMP CO.", "DENVER"],
                "frontier_marshal": ["J. DUBOIS, SMITH", "HELENA 1884"], "commemorative": ["PARRISH STAMP CO.", "DENVER 1926"],
                "souvenir_replica": ["MADE IN", "OCCUPIED JAPAN"]}[variant]
        B = Layer()
        for i, s in enumerate(back):
            m = text(s, 0, 0.095 if i == 0 else -0.095, 0.042, fit=0.29)
            if cheap:
                B.emboss(m, "zinc", 0.8)
            else:
                B.engrave(m, f, 0.06)
        if cheap:                                             # never gilded behind: bare stamped tin
            behind = (k.N[..., 1] > 0.5) & ~ball
            p.fill(behind, "zinc", 0.56, 0.4)
            flake = (smooth3(k.P, 0.05, 91) * 0.75 + blocks3(k.P, 0.014, 92) * 0.25 > 0.72) & (edge | ball | (plate & (np.hypot(k.x, k.z) > 0.215)))
            p.fill(flake & (k.N[..., 1] <= 0.5), "zinc", 0.58, 0.4)
        foot = shape(lambda d, px: [d.rectangle([px(a, 0.036), px(b, -0.036)], fill=255) for a, b in [(-0.21, -0.142), (0.145, 0.21)]]
                     and d.rectangle([px(-0.19, 0.006), px(0.215, -0.022)], fill=255))
        B.mul[foot] *= 0.62                                  # what the hinge, pin and catch shade
        p.decal(B, "back", plate)
        p.save("sheriff_badge", variant)

if __name__ == "__main__":
    kinds = {"revolver": revolver, "canteen": canteen, "flask": flask, "sheriff_badge": sheriff_badge}
    for name in sys.argv[1:] or list(kinds):
        kinds[name]()
