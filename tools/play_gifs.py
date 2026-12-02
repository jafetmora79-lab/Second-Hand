"""Joins build/play/<kind>/f*.png into build/play/<kind>.gif (the autoplayer's recording; see tests/debug_play.gd)."""
import glob, os, sys
from PIL import Image
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
for d in sorted(glob.glob("build/play/*/")):
    kind = os.path.basename(os.path.dirname(d))
    files = sorted(glob.glob(d + "f*.png"))
    if not files:
        continue
    ims = [Image.open(f).convert("P", palette=Image.ADAPTIVE, colors=128) for f in files]
    ims[0].save("build/play/%s.gif" % kind, save_all=True, append_images=ims[1:], duration=140, loop=0, optimize=True)
    print(kind, len(files), "frames", round(os.path.getsize("build/play/%s.gif" % kind) / 1e6, 1), "MB")
