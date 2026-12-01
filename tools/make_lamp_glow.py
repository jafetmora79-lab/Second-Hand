"""The banker's lamp's glow: its green glass alone, cut from the lamp's own texture and brightened, everything else black. The game
adds it as the shade's own light while the lamp is on (scripts/shop.gd _furnish).   python tools/make_lamp_glow.py"""
from PIL import Image
import numpy as np

a = np.asarray(Image.open("assets/shop/bankers_lamp_parts_Image_0.png").convert("RGB").resize((512, 512))).astype(np.float32) / 255.0
r, g, b = a[..., 0], a[..., 1], a[..., 2]
green = (g > r * 1.12) & (g > b * 1.12) & (g > 0.05)
out = np.zeros_like(a)
lit = np.clip(g * 0.75 + 0.12, 0, 1)                     # the paint's own shading, lifted: thin glass glows brighter
out[..., 0] = np.where(green, lit * 0.28, 0)
out[..., 1] = np.where(green, lit, 0)
out[..., 2] = np.where(green, lit * 0.30, 0)
Image.fromarray((out * 255).astype(np.uint8)).save("assets/shop/bankers_lamp_glow.png")
print("lamp glow: %d%% of the texture is glass" % round(green.mean() * 100))
