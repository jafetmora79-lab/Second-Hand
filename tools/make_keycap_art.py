"""The typewriter keycaps (assets/ui/tutorial/key_up.png, key_down.png): ivory in a brass rim, bevelled in whole pixels, drawn on a
22 x 24 grid at twice size and stretched by nine patches (the letter is set in the game's font by scripts/key_cap.gd).
Also the picture of the Precision kit, which has no tool models. python tools/make_keycap_art.py (from the project folder)."""
from PIL import Image, ImageDraw

OUT = "assets/ui/tutorial/"
INK = (38, 22, 10, 255); RIM = (150, 106, 46, 255); RIM_L = (214, 170, 88, 255); RIM_D = (96, 62, 26, 255)
IVORY = (240, 228, 196, 255); IVORY_L = (253, 246, 224, 255); IVORY_D = (206, 188, 148, 255); SIDE = (120, 84, 44, 255)

def key(down):
    im = Image.new("RGBA", (22, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    top = 2 if down else 0
    d.polygon([(2, top), (19, top), (21, top + 2), (21, 21), (19, 23), (2, 23), (0, 21), (0, top + 2)], fill=INK)
    d.rectangle([1, top + 2, 20, 21], fill=SIDE)                                   # the key's depth below
    base = 21 if down else 19
    d.polygon([(2, top + 1), (19, top + 1), (20, top + 2), (20, base - 1), (19, base), (2, base), (1, base - 1), (1, top + 2)], fill=RIM)
    d.line([(2, top + 1), (19, top + 1)], fill=RIM_L); d.line([(1, top + 2), (1, base - 1)], fill=RIM_L)
    d.line([(2, base), (19, base)], fill=RIM_D); d.line([(20, top + 2), (20, base - 1)], fill=RIM_D)
    d.rectangle([3, top + 3, 18, base - 2], fill=IVORY)
    d.line([(3, top + 3), (18, top + 3)], fill=IVORY_L); d.line([(3, top + 3), (3, base - 2)], fill=IVORY_L)
    d.line([(3, base - 2), (18, base - 2)], fill=IVORY_D); d.line([(18, top + 4), (18, base - 2)], fill=IVORY_D)
    return im.resize((44, 48), Image.NEAREST)

key(False).save(OUT + "key_up.png")
key(True).save(OUT + "key_down.png")

# the precision kit: a restoration manual, a tray of small parts and a watch wheel
im = Image.new("RGBA", (48, 36), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.rectangle([4, 6, 24, 30], fill=(104, 44, 30, 255), outline=INK); d.rectangle([7, 8, 22, 28], outline=(214, 170, 88, 255))
d.line([(5, 7), (5, 29)], fill=(150, 70, 46, 255)); d.rectangle([10, 13, 19, 15], fill=(240, 228, 196, 255))
d.rectangle([22, 22, 45, 32], fill=(92, 58, 30, 255), outline=INK); d.line([(30, 22), (30, 32)], fill=INK); d.line([(37, 22), (37, 32)], fill=INK)
for x, y, c in ((25, 26, RIM_L), (27, 29, IVORY), (33, 27, RIM), (34, 25, RIM_L), (40, 28, IVORY_D), (42, 25, RIM_L)):
    d.rectangle([x, y, x + 1, y + 1], fill=c)
for dx, dy in ((0, -9), (6, -6), (9, 0), (6, 6), (0, 9), (-6, 6), (-9, 0), (-6, -6)):
    d.rectangle([34 + dx - 1, 12 + dy - 1, 34 + dx + 1, 12 + dy + 1], fill=RIM, outline=INK)
d.ellipse([27, 5, 41, 19], fill=RIM, outline=INK); d.ellipse([30, 8, 38, 16], fill=RIM_L, outline=RIM_D); d.ellipse([32, 10, 36, 14], fill=INK)
im.resize((96, 72), Image.NEAREST).save("assets/ui/kits/precision.png")
print("key_up.png, key_down.png, kits/precision.png")
