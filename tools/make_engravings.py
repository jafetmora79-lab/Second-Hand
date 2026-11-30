"""The engraved details that were drawn as a plain brass block with three dark lines: now their own pixel art, lettered in the game's
font with exactly the words of their notes. The music box's is an aged brass plate with two pins; the others are cut into the metal.
python tools/make_engravings.py (from the project folder)."""
import random
from PIL import Image, ImageDraw, ImageFont

OUT = "assets/textures/antiques/"
FONT = ImageFont.truetype("assets/fonts/VeilPixel.ttf", 13)

def words(draw, w, lines, y, colour, light=None, step=15):
    for k, line in enumerate(lines):
        box = draw.textbbox((0, 0), line, font=FONT)
        x = (w - (box[2] - box[0])) // 2 - box[0]
        if light:                                               # the far lip of a cut catches the light
            draw.text((x + 1, y + k * step + 1), line, font=FONT, fill=light)
        draw.text((x, y + k * step), line, font=FONT, fill=colour)

def mask_text(im):
    """The font drawn without smoothing: every pixel wholly on or off."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255 if a > 110 else 0)
    return im

def plate(lines, size=(128, 70)):
    rng = random.Random(1931)
    w, h = size
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 0), (w - 5, 0), (w - 1, 4), (w - 1, h - 5), (w - 5, h - 1), (4, h - 1), (0, h - 5), (0, 4)], fill=(52, 34, 14, 255))
    d.polygon([(5, 2), (w - 6, 2), (w - 3, 5), (w - 3, h - 6), (w - 6, h - 3), (5, h - 3), (2, h - 6), (2, 5)], fill=(150, 116, 56, 255))
    d.line([(5, 2), (w - 6, 2)], fill=(192, 158, 88, 255)); d.line([(2, 5), (2, h - 6)], fill=(176, 142, 76, 255))
    d.line([(5, h - 3), (w - 6, h - 3)], fill=(98, 72, 32, 255)); d.line([(w - 3, 5), (w - 3, h - 6)], fill=(110, 82, 38, 255))
    for _ in range(420):                                        # tarnish, thicker toward the edges
        x, y = rng.randrange(3, w - 4), rng.randrange(3, h - 4)
        edge = min(x, w - x, y * 1.6, (h - y) * 1.6) / 30.0
        if rng.random() > edge * 0.75:
            c = rng.choice([(122, 94, 48, 255), (110, 86, 46, 255), (134, 106, 54, 255), (92, 86, 52, 255)])
            d.rectangle([x, y, x + 1, y], fill=c)
    d.rectangle([9, 6, w - 10, h - 7], outline=(100, 74, 34, 255))
    for x in (5, w - 7):                                        # the two pins that hold it
        y = h // 2 - 1
        d.rectangle([x, y, x + 2, y + 2], fill=(196, 168, 108, 255), outline=(58, 40, 18, 255))
        d.point((x + 1, y + 1), fill=(70, 50, 22, 255))
    words(d, w, lines, 11, (42, 26, 8, 255), (200, 170, 104, 255))
    return mask_text(im)

def cut(lines, size, colour=(34, 24, 12, 255), light=(232, 214, 168, 200)):
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    words(ImageDraw.Draw(im), size[0], lines, (size[1] - len(lines) * 15) // 2, colour, light)
    return mask_text(im)

plate(["To Edward,", "Christmas 1931.", "E.H."]).save(OUT + "music_box/dedication_plate.png")
cut(["No. 18472"], (80, 20)).save(OUT + "pocket_watch/serial_18472.png")
cut(["For Arthur Vale, with", "the gratitude of", "E. Harlan, 1946."], (136, 50)).save(OUT + "compass/arthur_vale.png")
import os
os.makedirs(OUT + "carriage_clock", exist_ok=True)
cut(["Ansonia,", "New York, 1898"], (104, 34)).save(OUT + "carriage_clock/ansonia_1898.png")
print("4 engravings")
