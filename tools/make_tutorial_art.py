"""Draws the tutorial's pixel art (assets/ui/tutorial/*.png): mice, arrows, a keycap, a pointer, a tick, an eye, a target frame.
Everything is drawn on a small grid and shown at whole multiples with nearest filtering, in the shop's brass, parchment and ink.
Run:  python tools/make_tutorial_art.py [out_dir]"""
import os, sys
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ui", "tutorial")
os.makedirs(OUT, exist_ok=True)

INK = (43, 25, 12, 255)
BRASS = (189, 143, 69, 255)
LIGHT = (240, 201, 113, 255)
DARK = (122, 84, 38, 255)
PARCH = (232, 214, 176, 255)
SHADE = (201, 178, 136, 255)
LIT = (196, 66, 40, 255)        # the button to press
GREEN = (88, 128, 62, 255)
CLEAR = (0, 0, 0, 0)
PAL = {".": CLEAR, "#": INK, "b": BRASS, "l": LIGHT, "d": DARK, "p": PARCH, "s": SHADE, "r": LIT, "g": GREEN}


def art(rows):
    w = max(len(r) for r in rows)
    im = Image.new("RGBA", (w, len(rows)), CLEAR)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            im.putpixel((x, y), PAL[ch])
    return im


def save(name, im):
    im.save(os.path.join(OUT, name + ".png"))


def outlined(im, colour=INK):
    """One pixel of ink round every solid pixel, so the art reads over wood and snow alike."""
    out = Image.new("RGBA", (im.width + 2, im.height + 2), CLEAR)
    for y in range(out.height):
        for x in range(out.width):
            inside = 0 <= x - 1 < im.width and 0 <= y - 1 < im.height and im.getpixel((x - 1, y - 1))[3] > 0
            if inside:
                out.putpixel((x, y), im.getpixel((x - 1, y - 1)))
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x - 1 + dx, y - 1 + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and im.getpixel((nx, ny))[3] > 0:
                    out.putpixel((x, y), colour)
                    break
    return out


def mouse(left=False, right=False):
    w, h = 18, 26
    im = Image.new("RGBA", (w, h), CLEAR)
    for y in range(h):
        # the body's outline: rounded at both ends
        inset = {0: 5, 1: 3, 2: 2, 3: 1, h - 1: 5, h - 2: 3, h - 3: 2, h - 4: 1}.get(y, 0)
        for x in range(inset, w - inset):
            edge = x in (inset, w - inset - 1) or y in (0, h - 1)
            c = INK if edge else (SHADE if x > w - 6 else PARCH)
            if not edge and y < 11:
                if left and x < w // 2:
                    c = LIT
                if right and x >= w // 2:
                    c = LIT
            im.putpixel((x, y), c)
    for x in range(1, w - 1):
        im.putpixel((x, 11), INK)
    for y in range(1, 11):
        im.putpixel((w // 2 - 1, y), INK)
        im.putpixel((w // 2, y), INK)
    for y in range(3, 8):                                     # the wheel
        im.putpixel((w // 2 - 1, y), BRASS)
        im.putpixel((w // 2, y), DARK)
    return outlined(im, LIGHT)


save("mouse", mouse())
save("mouse_left", mouse(left=True))
save("mouse_right", mouse(right=True))

ARROW = [                      # points right; the same above and below its middle row, so its edges run straight into the head
    "......l.....",
    "......ll....",
    "......lll...",
    "llllllllll..",
    "bbbbbbbbbbb.",
    "bbbbbbbbbbbb",
    "bbbbbbbbbbb.",
    "dddddddddd..",
    "......ddd...",
    "......dd....",
    "......d.....",
]
a = outlined(art(ARROW))
save("arrow_right", a)
save("arrow_left", a.transpose(Image.FLIP_LEFT_RIGHT))
save("arrow_down", a.transpose(Image.ROTATE_270))
save("arrow_up", a.transpose(Image.ROTATE_90))

# a drag: the left button held, with a double-headed sweep under it
drag = Image.new("RGBA", (40, 40), CLEAR)
drag.alpha_composite(mouse(left=True), (10, 0))
head = art(["...l", "..ll", ".lll", "llbb", ".bbb", "..dd", "...d"])
for x in range(5, 35):
    for y, c in ((32, LIGHT), (33, BRASS), (34, DARK)):
        drag.putpixel((x, y), c)
drag.alpha_composite(head, (2, 30))
drag.alpha_composite(head.transpose(Image.FLIP_LEFT_RIGHT), (34, 30))
save("mouse_drag", outlined(drag))

# a keycap, to be stretched (nine-slice, 5 px borders); its letter is set in the game's font
key = Image.new("RGBA", (20, 20), CLEAR)
for y in range(20):
    for x in range(20):
        corner = (x in (0, 19) and y in (0, 19)) or (x in (0, 19) and y in (1, 18)) or (x in (1, 18) and y in (0, 19))
        if corner:
            continue
        if x in (0, 19) or y in (0, 19) or (x in (1, 18) and y in (1, 18)):
            c = INK
        elif y >= 15:
            c = DARK
        elif x in (1, 2) or y in (1, 2):
            c = LIGHT
        elif x >= 16 or y >= 13:
            c = SHADE
        else:
            c = PARCH
        key.putpixel((x, y), c)
save("keycap", key)

save("pointer", outlined(art([
    "p.......", "pp......", "ppp.....", "pppp....", "ppppp...", "pppppp..", "ppppppp.", "pppppsss", "ppsps...", "ps.pps..", "p...pps.", ".....ps.",
])))
save("check", outlined(art([
    "..........gg", ".........ggg", "........ggg.", ".......ggg..", "gg....ggg...", "ggg..ggg....", ".gggggg.....", "..gggg......", "...gg.......",
])))
save("eye", outlined(art([
    "......llllll......", "...llbbbbbbbbll...", ".llbbppp##pppbbll.", "lbbppp####ppppbbbl", "bbpppp####pppppbbd", ".ddbpppp##pppbddd.", "...ddbbbbbbbbdd...",
    "......dddddd......",
])))
save("marker", outlined(art(["lllll", "lbbbd", "lbbd.", "lbd..", "ld..."])))

# the target frame: brass corner brackets (nine-slice, 10 px borders), nothing across the middle
f = Image.new("RGBA", (24, 24), CLEAR)
for k in range(9):
    for t, c in ((1, LIGHT), (2, BRASS), (3, DARK)):
        for x, y in ((k, t), (t, k), (23 - k, t), (23 - t, k), (k, 23 - t), (t, 23 - k), (23 - k, 23 - t), (23 - t, 23 - k)):
            f.putpixel((x, y), c)
save("frame", outlined(f.crop((1, 1, 23, 23))))
print("tutorial art in", OUT, len(os.listdir(OUT)))
