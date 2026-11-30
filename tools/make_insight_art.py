"""The two pixel emblems beside the piece: Expert Insight (a brass eye on dark leather, engraved round) and the jeweller's loupe.
python tools/make_insight_art.py (from the project folder)."""
from PIL import Image, ImageDraw

OUT = "assets/ui/tutorial/"
K = (20, 11, 5, 255); LEATHER = (48, 27, 15, 255); LEATHER2 = (62, 36, 19, 255)
BRASS_D = (122, 82, 30, 255); BRASS = (186, 137, 55, 255); BRASS_L = (232, 190, 98, 255); GOLD = (255, 228, 150, 255)
WHITE = (236, 222, 190, 255); IRIS = (104, 66, 26, 255)

def plate():
    im = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(5, 0), (22, 0), (27, 5), (27, 22), (22, 27), (5, 27), (0, 22), (0, 5)], fill=K)
    d.polygon([(5, 1), (22, 1), (26, 5), (26, 22), (22, 26), (5, 26), (1, 22), (1, 5)], fill=BRASS)
    d.line([(5, 1), (22, 1)], fill=BRASS_L); d.line([(1, 5), (1, 22)], fill=BRASS_L)
    d.line([(5, 26), (22, 26)], fill=BRASS_D); d.line([(26, 5), (26, 22)], fill=BRASS_D)
    d.polygon([(6, 3), (21, 3), (24, 6), (24, 21), (21, 24), (6, 24), (3, 21), (3, 6)], fill=LEATHER, outline=K)
    for x, y in ((5, 5), (22, 5), (5, 22), (22, 22)):          # engraved rivets
        d.point((x, y), fill=BRASS_L); d.point((x + 1, y + 1), fill=BRASS_D)
    for x in range(9, 19, 3):                                  # engraved ticks
        d.point((x, 5), fill=BRASS_D); d.point((x, 22), fill=BRASS_D)
    return im, d

im, d = plate()
lid_top = [(5, 14), (7, 11), (10, 9), (13, 8), (14, 8), (17, 9), (20, 11), (22, 14)]
lid_low = [(20, 16), (17, 18), (14, 19), (13, 19), (10, 18), (7, 16)]
d.polygon(lid_top + lid_low, fill=WHITE, outline=BRASS_L)
d.line(lid_top, fill=GOLD)
d.ellipse([10, 10, 17, 17], fill=IRIS, outline=K)
d.rectangle([12, 12, 15, 15], fill=K)
d.point((12, 12), fill=GOLD); d.point((15, 15), fill=BRASS)
for p in ((13, 6), (14, 6), (8, 8), (19, 8)):                  # three short lashes of light
    d.point(p, fill=GOLD)
im.save(OUT + "eye.png")

im, d = plate()
d.ellipse([6, 6, 18, 18], fill=(150, 170, 176, 255), outline=K)
d.ellipse([7, 7, 17, 17], outline=BRASS_L)
d.ellipse([8, 8, 16, 16], outline=BRASS_D)
d.line([(10, 11), (12, 9)], fill=(240, 248, 250, 255))
for k in range(0, 3):
    d.line([(16 + k, 17), (21 + k, 22)] if k < 2 else [(17, 16), (22, 21)], fill=BRASS if k else BRASS_L)
d.line([(16, 18), (20, 22)], fill=K)
im.save(OUT + "loupe.png")
print("eye.png, loupe.png")
