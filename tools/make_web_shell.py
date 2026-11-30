"""Builds the branded web loading page and the startup splash from the game's own pictures and font.

1. godot --path . -s tests/title_shot.gd        (the picture: tools/shots/title_a.png)
2. python tools/make_web_shell.py               (writes web/shell.html and assets/ui/boot_splash.png)
Run from the project folder. web/shell.html is what the Web export uses (export_presets.cfg).
"""
import base64, io, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

full = Image.open("tools/shots/title_a.png").convert("RGB")
jpg = io.BytesIO()
full.resize((1920, 1080), Image.LANCZOS).save(jpg, "JPEG", quality=80, optimize=True, progressive=True)     ## the page: seen first, kept light
picture = full.resize((1920, 1080), Image.LANCZOS)                                                         ## the engine's splash, drawn at this size

def uri(mime, data):
    return "data:%s;base64,%s" % (mime, base64.b64encode(data).decode("ascii"))

page = open("web/shell_template.html", encoding="utf-8").read()
for key, value in (("@@PICTURE@@", uri("image/jpeg", jpg.getvalue())),
                   ("@@FONT@@", uri("font/ttf", open("assets/fonts/VeilPixel.ttf", "rb").read())),
                   ("@@FRAME@@", uri("image/png", open("assets/ui/dark_long.png", "rb").read()))):
    page = page.replace(key, value)
open("web/shell.html", "w", encoding="utf-8", newline="\n").write(page)
open("web/.gdignore", "w").close()

# the splash the engine shows for a moment once downloaded: the same picture and title, so the two screens run together
splash = picture.convert("RGBA")
w, h = splash.size
shade = Image.new("RGBA", (1, h))
for y in range(h):
    k = y / h
    a = 0.62 * max(0.0, 1 - k / 0.4) + 0.9 * max(0.0, (k - 0.55) / 0.45)
    shade.putpixel((0, y), (16, 10, 22, int(255 * min(1.0, a))))
splash = Image.alpha_composite(splash, shade.resize((w, h)))
draw = ImageDraw.Draw(splash)
font = ImageFont.truetype("assets/fonts/VeilPixel.ttf", int(h * 0.15))
text = "WORTH A FORTUNE"
box = draw.textbbox((0, 0), text, font=font)
x, y = (w - (box[2] - box[0])) // 2 - box[0], int(h * 0.06) - box[1]
for dy, colour in ((h * 19 // 720, (42, 18, 8)), (h * 10 // 720, (107, 52, 20)), (0, (255, 233, 184))):
    draw.text((x, y + dy), text, font=font, fill=colour, stroke_width=max(1, h // 540), stroke_fill=colour)      ## (closes the hairlines between the font's square pixels)
# (stored at 720p in 256 colours: it is in the download, and on screen only for a moment)
small = splash.convert("RGB").resize((1280, 720), Image.LANCZOS).quantize(256, method=Image.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
small.save("assets/ui/boot_splash.png", optimize=True)
print("web/shell.html %d KB, boot_splash.png %d KB" % (os.path.getsize("web/shell.html") // 1024, os.path.getsize("assets/ui/boot_splash.png") // 1024))
