"""Builds the branded web loading page and the startup splash from the game's own pictures and font.

1. godot --path . -s tests/title_shot.gd        (the picture: tools/shots/title_a.png)
2. python tools/make_web_shell.py               (writes web/shell.html and assets/ui/boot_splash.png)
Run from the project folder. web/shell.html is what the Web export uses (export_presets.cfg).
"""
import base64, io, os
from PIL import Image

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
                   ("@@LOGO@@", uri("image/png", open("art_src/title/logo_big.png", "rb").read())),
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
sign = Image.open("art_src/title/logo_big.png").convert("RGBA")
sw = int(w * 0.46)
sign = sign.resize((sw, round(sign.height * sw / sign.width)), Image.LANCZOS)
splash.alpha_composite(sign, ((w - sw) // 2, int(h * 0.025)))
# (stored at 720p in 256 colours: it is in the download, and on screen only for a moment)
small = splash.convert("RGB").resize((1280, 720), Image.LANCZOS).quantize(256, method=Image.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
small.save("assets/ui/boot_splash.png", optimize=True)
print("web/shell.html %d KB, boot_splash.png %d KB" % (os.path.getsize("web/shell.html") // 1024, os.path.getsize("assets/ui/boot_splash.png") // 1024))
