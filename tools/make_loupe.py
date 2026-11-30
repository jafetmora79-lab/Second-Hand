"""The magnifying glass as pixel art: an aged brass rim with a few bright facets, a brass collar, a dark wooden handle and a faint
glint on the glass, on a clear ground. Drawn small and shown with square pixels, like the shop's other textures.

Writes assets/ui/magnifier.png (the glass itself is clear: the game draws the magnified view behind it).
Run:  python tools/make_loupe.py
The lens's centre and the inner radius of its glass, in this picture's pixels, are CENTRE and GLASS (scripts/loupe.gd reads the same).
"""
import math, os, random
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = H = 128
CENTRE = (48.0, 48.0)
GLASS, RIM = 38.0, 45.0

OUT = (24, 14, 8, 255)
BRASS = [(78, 52, 22), (112, 78, 32), (150, 108, 46), (188, 142, 64), (222, 182, 98), (250, 226, 156)]
WOOD = [(36, 17, 8), (56, 28, 14), (76, 40, 20), (100, 56, 28), (132, 78, 40)]


def main():
    rng = random.Random(1956)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    d = (math.sqrt(0.5), math.sqrt(0.5))
    for y in range(H):
        for x in range(W):
            rx, ry = x + 0.5 - CENTRE[0], y + 0.5 - CENTRE[1]
            r = math.hypot(rx, ry)
            along = rx * d[0] + ry * d[1]
            across = -rx * d[1] + ry * d[0]
            # the handle, out to the lower right
            half = 0.0
            if RIM - 1 <= along < RIM + 13:
                half = 6.5 if along < RIM + 4 or along >= RIM + 10 else 5.0                   # the collar's two bands
                colours, shade = BRASS, 3
            elif RIM + 13 <= along < RIM + 58:
                t = (along - RIM - 13) / 45.0
                half = 5.6 + 2.6 * math.sin(math.pi * min(1.0, t * 1.08))                     # a turned grip, swelling then closing
                colours, shade = WOOD, 2
            elif RIM + 58 <= along < RIM + 63:
                half = 5.0
                colours, shade = BRASS, 2
            if half and abs(across) <= half:
                s = shade + (1 if across < -half * 0.35 else (-1 if across > half * 0.4 else 0))
                if -half * 0.55 < across < -half * 0.3:
                    s += 1
                if colours is WOOD and rng.random() < 0.12:
                    s -= 1
                c = colours[max(0, min(len(colours) - 1, s))] + (255,)
                px[x, y] = OUT if abs(across) > half - 1.1 or along >= RIM + 62 else c
            if GLASS <= r <= RIM:
                a = math.atan2(ry, rx)
                facet = math.floor(a / (math.tau / 20)) * (math.tau / 20) + math.tau / 40
                lit = 0.5 + 0.5 * (math.cos(facet) * -0.6 + math.sin(facet) * -0.8)
                s = int(round(0.4 + lit * 3.8))
                if r < GLASS + 1.2 or r > RIM - 1.2:
                    px[x, y] = OUT
                else:
                    if r < GLASS + 2.4:
                        s -= 1                                                                # the bevel down to the glass
                    if rng.random() < 0.1:
                        s -= 1                                                                # tarnish
                    if lit > 0.93 and GLASS + 2.4 < r < RIM - 2.4:
                        s = 5
                    px[x, y] = BRASS[max(0, min(5, s))] + (255,)
            elif r < GLASS:
                a = math.degrees(math.atan2(ry, rx))
                if GLASS - 8 < r < GLASS - 4 and -158 < a < -108:
                    px[x, y] = (255, 248, 230, 62)                                            # the glint, upper left
                elif GLASS - 12 < r < GLASS - 10 and -142 < a < -122:
                    px[x, y] = (255, 248, 230, 40)
                elif GLASS - 5 < r < GLASS - 3 and 28 < a < 58:
                    px[x, y] = (255, 240, 210, 28)
                elif r > GLASS - 2.2:
                    px[x, y] = (20, 12, 6, 70)                                                # the rim's shadow on the glass
    im.save(os.path.join(ROOT, "assets", "ui", "magnifier.png"))
    print("magnifier drawn")


main()
