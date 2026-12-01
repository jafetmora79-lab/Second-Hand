"""The closing page's art, from the owner's icon sheet (art_src/closing/sheet.webp): each icon and ornament cut out with a clear
background, brought down to its own pixel grid.   python tools/make_closing_art.py"""
from collections import deque
from PIL import Image

SHEET = "art_src/closing/sheet.webp"
OUT = "assets/ui/closing/%s.png"
# name: (box on the sheet, the height it is drawn at)
PIECES = {
    "crate": ((138, 162, 310, 324), 34), "tag": ((340, 168, 492, 316), 34), "coins": ((512, 162, 686, 322), 34),
    "scales": ((708, 160, 874, 318), 34), "books": ((900, 160, 1066, 310), 34), "sparkle": ((1092, 160, 1230, 305), 34),
    "tools": ((1252, 162, 1398, 308), 34), "divider": ((368, 408, 1168, 468), 20), "corner": ((108, 408, 322, 600), 44),
    "laurel_l": ((250, 520, 408, 782), 66), "laurel_r": ((1128, 520, 1284, 782), 66),
    "arrow_l": ((468, 588, 694, 698), 26), "arrow_r": ((850, 588, 1074, 698), 26),
}


def cut(im):
    """The paper the sheet is drawn on, made clear: everything near its colour that is reached from the edge of the box."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    paper = lambda p: p[0] > 235 and p[1] > 218 and p[2] > 188 and p[0] - p[2] < 68
    seen = set()
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h) or not paper(px[x, y]):
            continue
        seen.add((x, y))
        px[x, y] = (0, 0, 0, 0)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return im.crop(im.getbbox())


sheet = Image.open(SHEET)
for name, (box, height) in PIECES.items():
    im = cut(sheet.crop(box))
    size = (max(1, round(im.width * height / im.height)), height)
    small = im.convert("RGBa").resize(size, Image.BOX).convert("RGBA")       # (premultiplied: no pale fringe)
    r, g, b, a = small.split()
    small = Image.merge("RGBA", (r, g, b, a.point(lambda v: 255 if v > 110 else 0)))
    if name == "divider":                      # drawn out to the page's width: the middle ornament, its line carried on either side
        half = small.width // 2
        mid = small.crop((half - 20, 0, half + 20, height))
        line = small.crop((20, 0, 21, height))
        long = Image.new("RGBA", (880, height))
        for x in range(880):
            long.paste(line, (x, 0))
        long.paste(Image.new("RGBA", (40, height)), (420, 0))
        long.paste(mid, (420, 0))
        small = long
    if name == "corner":                       # the ornament alone: the stray tip below it is another piece's
        a = small.split()[3].load()
        seen, groups = set(), []
        for sy in range(small.height):
            for sx in range(small.width):
                if a[sx, sy] and (sx, sy) not in seen:
                    group, q = [], [(sx, sy)]
                    seen.add((sx, sy))
                    while q:
                        x, y = q.pop()
                        group.append((x, y))
                        for nx in (x - 1, x, x + 1):
                            for ny in (y - 1, y, y + 1):
                                if 0 <= nx < small.width and 0 <= ny < small.height and a[nx, ny] and (nx, ny) not in seen:
                                    seen.add((nx, ny))
                                    q.append((nx, ny))
                    groups.append(group)
        keep = max(groups, key=len)
        for group in groups:
            if group is not keep:
                for p in group:
                    small.putpixel(p, (0, 0, 0, 0))
        small = small.crop(small.getbbox())
    small.save(OUT % name)
    print(name, small.size)

# the night picture, from tools/render_closing_night.gd's view (tools/shots/far_pick.png), brought down to pixel art
import os
from PIL import ImageEnhance
if os.path.exists("tools/shots/far_pick.png"):
    im = Image.open("tools/shots/far_pick.png").convert("RGB")
    cw = min(im.width, int(im.height * 200 / 188))
    im = im.crop(((im.width - cw) // 2, 0, (im.width - cw) // 2 + cw, im.height))
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.08)).enhance(1.12)
    pic = im.resize((200, 188), Image.BOX).quantize(64, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    px = pic.load()
    for y in range(188):
        for x in range(200):
            d = max(abs(x - 100) / 100.0, abs(y - 94) / 94.0)
            k = 1.0 - max(0.0, d - 0.78) * 0.9
            px[x, y] = tuple(int(c * k) for c in px[x, y])
    pic.save("assets/ui/closing/shop_night.png")
