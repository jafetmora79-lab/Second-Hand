"""The restoration layers: transparent overlays in each model's own texture layout, one set per kind, shared by its five variants.
The game fades each one out as its bench task is done (scripts/frontier/frontier_bench.gd):
assets/frontier/<kind>/layer_<name>.png (RGBA). The buckle's face has its own flat layout, so its layers are painted there.
    python tools/frontier/condition_layers.py [kind ...]
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frontier_textures as ft
from buckle_textures import noise, blocks, W, H

ROOT = ft.ROOT
SIZE = 512

def save(kind, name, colour, alpha):
    """colour: (h, w, 3) or one colour; alpha: (h, w) 0..1."""
    a = np.clip(alpha, 0, 1)
    rgb = np.broadcast_to(np.asarray(colour, np.float32), a.shape + (3,)).copy()
    # paint carried out past the shapes, so filtering never pulls in black
    im = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8), "RGBA")
    if im.width > SIZE:
        im = im.resize((SIZE, SIZE), Image.BOX)
    os.makedirs(os.path.join(ROOT, "assets", "frontier", kind), exist_ok=True)
    im.save(os.path.join(ROOT, "assets", "frontier", kind, "layer_%s.png" % name), optimize=True)
    print(kind, name, round(float((a > 0.05).mean()), 3))

def grime(k, where, seed, heavy=0.62, cell=0.05):
    """Caked dirt in blotches over `where`: dark brown, painted in dabs."""
    P = k.P
    n = ft.smooth3(P, cell, seed) * 0.65 + ft.blocks3(P, 0.014, seed + 1) * 0.35
    a = np.where(where, np.clip((n - 0.34) * 2.6, 0, 1) * heavy, 0)
    a = np.where(where & (ft.blocks3(P, 0.008, seed + 2) > 0.9), np.maximum(a, heavy * 0.9), a)
    tone = ft.blocks3(P, 0.012, seed + 3)[..., None]
    return np.array([34, 23, 12], np.float32) + tone * np.array([46, 32, 16], np.float32), a

def haze(k, where, seed):
    """A dull film and fine scratches: what polishing takes off."""
    P = k.P
    n = ft.smooth3(P, 0.09, seed) * 0.6 + ft.blocks3(P, 0.02, seed + 1) * 0.4
    a = np.where(where, 0.1 + 0.28 * n, 0)
    colour = np.broadcast_to(np.array([92, 84, 70], np.float32), a.shape + (3,)).copy()
    rng = np.random.default_rng(seed)
    pts = P[where & k.cover]
    for _ in range(45):
        c = pts[rng.integers(len(pts))]
        d = rng.normal(size=3)
        d /= np.linalg.norm(d)
        e = np.cross(d, rng.normal(size=3))
        e /= np.linalg.norm(e)
        q = P - c
        m = where & (np.abs(q[..., 0]) < 0.06) & (np.abs(q[..., 1]) < 0.06) & (np.abs(q[..., 2]) < 0.06)
        if not m.any():
            continue
        ys, xs = np.nonzero(m)
        qm = q[ys, xs]
        hit = (np.abs(qm @ d) < rng.uniform(0.008, 0.028)) & (np.abs(qm @ e) < 0.0012)
        a[ys[hit], xs[hit]] = 0.38
        colour[ys[hit], xs[hit]] = (176, 164, 140)
    return colour, a

def revolver():
    k = ft.Skin("revolver")
    r, g, b = k.src[..., 0], k.src[..., 1], k.src[..., 2]
    grip = (k.x > 0.2) & (k.z < 0.075) & (r > g * 1.3)
    steel = ~grip
    save("revolver", "grip", *grime(k, grip, 11, 0.55))
    decor = steel & (((k.x > -0.44) & (k.x < -0.03) & (k.z > 0.13) & (k.z < 0.19)) | ((k.x > -0.03) & (k.x < 0.27) & (k.z > 0.0) & (k.z < 0.15)))
    save("revolver", "engraving", *grime(k, decor, 21, 0.46, 0.03))
    save("revolver", "polish", *haze(k, steel, 31))

def canteen():
    k = ft.Skin("canteen")
    r, g, b = k.src[..., 0], k.src[..., 1], k.src[..., 2]
    leather = r > g * 1.38
    dist = np.hypot(k.x - 0.03, k.z + 0.11)
    covering = leather & (k.z < 0.33)
    colour, a = grime(k, covering, 41, 0.48, 0.11)
    ring = np.abs(ft.smooth3(k.P, 0.09, 45) - 0.58) < 0.012                   ## tide lines left by water
    a = np.where(covering & ring, np.maximum(a, 0.5), a)
    colour = np.where((covering & ring)[..., None], np.array([46, 28, 14], np.float32), colour)
    save("canteen", "covering", colour, a)
    save("canteen", "decor", *grime(k, (np.abs(k.y) > 0.12) & (dist < 0.2), 51, 0.44, 0.035))
    wear = (ft.smooth3(k.P, 0.03, 61) * 0.6 + ft.blocks3(k.P, 0.012, 62) * 0.4 > 0.55)
    save("canteen", "strapwear", np.where((ft.blocks3(k.P, 0.009, 63) > 0.72)[..., None], np.array([132, 98, 64], np.float32), np.array([32, 20, 10], np.float32)),
         np.where(wear, 0.6, 0.2))

def flask():
    k = ft.Skin("flask")
    emblem = k.part == 100
    top = (k.z > 0.285) & ~emblem
    band = (k.z < 0.207) & (k.z > -0.39) & ~top
    metal = ~band & ~emblem
    colour, a = grime(k, band | emblem, 71, 0.46, 0.12)
    soft = np.clip((ft.smooth3(k.P, 0.09, 75) - 0.6) * 3, 0, 1) * (ft.blocks3(k.P, 0.012, 76) * 0.5 + 0.5)    ## dried, bleached places
    pale = (soft > 0.05) & (band | emblem)
    a = np.where(pale, np.maximum(a * (1 - soft), soft * 0.42), a)
    colour = np.where(pale[..., None], colour * (1 - soft[..., None]) + np.array([150, 112, 76], np.float32) * soft[..., None], colour)
    save("flask", "leather", colour, a)
    front = (k.y < -0.07) & band
    save("flask", "decor", *grime(k, (front | emblem) & (np.abs(k.x) < 0.27) & (k.z < 0.12) & (k.z > -0.27), 81, 0.42, 0.035))
    save("flask", "polish", *haze(k, metal, 91))
    # a run of the top seam burst open: a dark gap, the old thread's torn ends
    gap = (k.y < -0.05) & (k.x > -0.2) & (k.x < 0.07) & (np.abs(k.z - 0.172 + 0.004 * np.sin(k.x * 70)) < 0.013) & ~emblem
    a = np.where(gap, 1.0, 0.0)
    colour = np.broadcast_to(np.array([16, 9, 5], np.float32), a.shape + (3,)).copy()
    for x0, lean in [(-0.185, 0.5), (-0.13, -0.7), (-0.065, 0.35), (0.0, -0.45), (0.052, 0.8)]:
        end = gap & (np.abs(k.x - x0 - (k.z - 0.172) * lean) < 0.003)
        colour[end] = (190, 146, 86)
    save("flask", "stitch", colour, a)

def sheriff_badge():
    k = ft.Skin("sheriff_badge")
    r = np.hypot(k.x, k.z)
    front = (k.N[..., 1] < -0.8) & (r < 0.24)
    save("sheriff_badge", "engraving", *grime(k, front, 101, 0.4, 0.03))
    save("sheriff_badge", "polish", *haze(k, np.ones_like(front), 111))

def belt_buckle():
    rng = np.random.default_rng(121)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2))
    n = noise(W, H, 26, rng) * 0.65 + blocks(W, H, 6, rng) * 0.35
    a = np.where(r < 0.94, np.clip((n - 0.34) * 2.6, 0, 1) * 0.46, 0)
    a = np.where((r < 0.94) & (blocks(W, H, 3, rng) > 0.9), 0.45, a)
    colour = np.array([34, 23, 12], np.float32) + blocks(W, H, 5, rng)[..., None] * np.array([46, 32, 16], np.float32)
    save("belt_buckle", "engraving", colour, a)
    for name, w, h in [("polish_face", W, H), ("polish_body", 512, 512)]:
        n = noise(w, h, 40, rng) * 0.6 + blocks(w, h, 9, rng) * 0.4
        a = 0.08 + 0.28 * n
        im = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(im)
        for _ in range(40):
            x, y = rng.uniform(0, w), rng.uniform(0, h)
            t = rng.uniform(0, np.pi)
            L = rng.uniform(4, 16)
            d.line((x, y, x + np.cos(t) * L, y + np.sin(t) * L), fill=255, width=1)
        s = np.asarray(im) > 128
        colour = np.broadcast_to(np.array([92, 84, 70], np.float32), a.shape + (3,)).copy()
        colour[s] = (176, 164, 140)
        a[s] = 0.38
        save("belt_buckle", name, colour, a)

if __name__ == "__main__":
    kinds = {"belt_buckle": belt_buckle, "revolver": revolver, "canteen": canteen, "flask": flask, "sheriff_badge": sheriff_badge}
    for name in sys.argv[1:] or list(kinds):
        kinds[name]()
