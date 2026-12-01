"""The title sign (the owner's art): its white ground made clear and brought down to the size it is shown at.  python tools/make_logo.py"""
from collections import deque
from PIL import Image

im = Image.open("art_src/title/worth_a_fortune.webp").convert("RGBA")
w, h = im.size
px = im.load()
paper = lambda p: p[3] < 20 or (p[0] > 236 and p[1] > 232 and p[2] > 224)
q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
seen = set()
while q:
    x, y = q.popleft()
    if (x, y) in seen or not (0 <= x < w and 0 <= y < h) or not paper(px[x, y]):
        continue
    seen.add((x, y))
    px[x, y] = (0, 0, 0, 0)
    q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
im = im.crop(im.getbbox())
big = im.convert("RGBa").resize((900, round(im.height * 900 / im.width)), Image.LANCZOS).convert("RGBA")
big.save("art_src/title/logo_big.png")                  # for the loading page and the splash (tools/make_web_shell.py)
small = im.convert("RGBa").resize((420, round(im.height * 420 / im.width)), Image.LANCZOS).convert("RGBA")
r, g, b, a = small.split()
Image.merge("RGBA", (r, g, b, a.point(lambda v: 255 if v > 110 else 0))).save("assets/ui/title/logo.png")
print(small.size)
