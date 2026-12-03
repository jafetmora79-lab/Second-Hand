"""Adds two export presets for the web's tiered download: 'WebCore' (what the menu and the tutorial need, index.pck) and 'WebLate'
(everything else, late.pck, fetched while the menu is up). Run from the project root; rerun after assets are added.
  godot --headless --export-release "WebCore" build/web/index.html
  godot --headless --export-pack "WebLate" build/web/late.pck"""
import glob, os, re
CORE_PEOPLE = {"trapper"}
CORE_ITEMS = {"music_box"}
LATE_AUDIO = ["closing", "ending_bad", "ending_good"]

def late_files():
    out = []
    for f in sorted(glob.glob("assets/people/*")):
        n = os.path.basename(f)
        if n.endswith(".import"):
            continue
        stem = re.sub(r"(_Image_0)?\.(glb|png)$", "", n)
        if stem not in CORE_PEOPLE:
            out.append(f)
    for f in sorted(glob.glob("assets/items/*")):
        n = os.path.basename(f)
        if n.endswith(".import") or n.startswith("music_box"):
            continue
        out.append(f)
    for f in sorted(glob.glob("assets/frontier/**/*", recursive=True)):
        if os.path.isfile(f) and not f.endswith(".import"):
            out.append(f)
    for a in LATE_AUDIO:
        out.append("assets/audio/music/%s.wav" % a)
    return [("res://" + f.replace("\\", "/")) for f in out if os.path.exists(f)]

text = open("export_presets.cfg", newline="").read()
nl = "\r\n" if "\r\n" in text else "\n"
text = text.replace("\r\n", "\n")
text = re.sub(r"\n\[preset\.[12]\].*", "\n", text, flags=re.S).rstrip("\n") + "\n"      # drop an earlier run's presets
m = re.search(r"\[preset\.0\]\n(.*?)\n\[preset\.0\.options\]\n(.*?)(?=\n\[preset\.|\Z)", text, flags=re.S)
head, opts = m.group(1), m.group(2)
files = late_files()
pat = [f[len("res://"):] for f in files]
def preset(i, name, head_edit):
    h = head_edit(head.replace('name="Web"', 'name="%s"' % name))
    return "\n[preset.%d]\n%s\n\n[preset.%d.options]\n%s\n" % (i, h, i, opts)
def core(h):
    ex = re.search(r'exclude_filter="(.*?)"', h).group(1)
    return h.replace(ex, ex + ", " + ", ".join(pat), 1)
def late(h):
    h = h.replace('export_filter="all_resources"', 'export_filter="resources"')
    h = re.sub(r'(include_filter=".*?"\n)', r'\1export_files=PackedStringArray(%s)\n' % ", ".join('"%s"' % f for f in files), h, count=1)
    return h
text += preset(1, "WebCore", core) + preset(2, "WebLate", late)
open("export_presets.cfg", "w", newline="").write(text.replace("\n", nl))
print(len(files), "late files")
