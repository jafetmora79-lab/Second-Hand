"""The Meshy counter's front screen came out uneven: the second post (left of the customer's opening) some 6 cm shorter than the other
three, and the three rails at three heights. This brings that post, the rails and the panes' tops level with the right-hand bay and
centres the customer's opening on the counter, by moving only those vertices in assets/shop/counter_u_shell.glb. Run after tools/strip_counter.py (running it twice changes nothing):
    python tools/level_counter_post.py
"""
import json, os, struct
import numpy as np

PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "shop", "counter_u_shell.glb")
RAIL = 1.257                     # the underside of the right-hand rail, metres in the shop
PANE = 1.260                     # the top of a pane
SHORT = 1.28                     # a post whose cap tops out under this is the short one

data = bytearray(open(PATH, "rb").read())
jlen = struct.unpack_from("<I", data, 12)[0]
g = json.loads(bytes(data[20:20 + jlen]))
bin0 = 20 + jlen + 8
prim = g["meshes"][0]["primitives"][0]


def view(a, dtype, n):
    acc = g["accessors"][a]
    bv = g["bufferViews"][acc["bufferView"]]
    assert bv.get("byteStride", np.dtype(dtype).itemsize * n) == np.dtype(dtype).itemsize * n
    return bin0 + bv.get("byteOffset", 0) + acc.get("byteOffset", 0), acc["count"] * n


start, count = view(prim["attributes"]["POSITION"], "<f4", 3)
p = np.frombuffer(bytes(data[start:start + count * 4]), "<f4").reshape(-1, 3).copy()
kind = "<u2" if g["accessors"][prim["indices"]]["componentType"] == 5123 else "<u4"
istart, icount = view(prim["indices"], kind, 1)
index = np.frombuffer(bytes(data[istart:istart + icount * np.dtype(kind).itemsize]), kind)

# model space to the shop (Shop._u_counter's fit, and the glass shader squashing the screens above y 0.075)
PER_METRE = 1.0 / (3.6366 * 0.55)
shown = np.where(p[:, 1] > 0.075, 0.075 + (p[:, 1] - 0.075) * 0.55, p[:, 1])
x, y, z = p[:, 0] * 2.6, shown * 3.6366 + 0.77212, p[:, 2] * 1.6 + 0.06

# the separate pieces of the mesh (vertices joined by triangles, doubles welded)
key = {}
vid = np.array([key.setdefault(tuple(np.round(v, 4)), len(key)) for v in p])
parent = list(range(len(key)))


def root(a):
    while parent[a] != a:
        parent[a] = parent[parent[a]]
        a = parent[a]
    return a


for tri in index.reshape(-1, 3):
    a = root(vid[tri[0]])
    for i in tri[1:]:
        parent[root(vid[i])] = a
pieces = {}
for i in range(len(p)):
    pieces.setdefault(root(vid[i]), []).append(i)

# the short post's own pieces: those standing between x -0.30 and -0.16, taken together
posts = [v for v in pieces.values() if z[v].max() < -0.5 and x[v].min() > -0.30 and x[v].max() < -0.16 and y[v].max() > 1.1]
short = bool(posts) and max(y[v].max() for v in posts) < SHORT
moved = 0
for v in pieces.values():
    v = np.array(v)
    if z[v].max() >= -0.5 or y[v].max() <= 1.1 or x[v].min() < -0.9 or x[v].max() > 0.9:
        continue
    top = v[y[v] > 1.1]
    if x[v].max() - x[v].min() > 0.2:
        if y[v].min() > 1.1:                                    # a rail
            lift = RAIL - y[v].min()
            if abs(lift) > 0.004:
                p[v, 1] += lift * PER_METRE
                moved += len(v)
        else:                                                   # a pane: its top edge
            off = top[np.abs(y[top] - PANE) > 0.004]
            p[off, 1] += (PANE - y[off]) * PER_METRE
            moved += len(off)
    elif short and x[v].min() > -0.30 and x[v].max() < -0.16:
        p[top, 1] += 0.056 * PER_METRE
        moved += len(top)

# the customer's opening: the two middle posts stood about 3 cm right of the counter's middle (centres -0.23 and 0.288), so the mat
# between them looked off. Both, with the rail ends and panes that meet them, move over to stand evenly about the middle.
OFF = 0.029
third = [v for v in pieces.values() if z[v].max() < -0.5 and 0.2 < x[v].min() and x[v].max() < 0.36 and y[v].max() > 1.1]
if third and max(x[v].max() for v in third) > 0.32:
    for v in pieces.values():
        v = np.array(v)
        if z[v].max() >= -0.5 or y[v].max() <= 1.1:
            continue
        near = v[((x[v] > -0.30) & (x[v] < -0.16)) | ((x[v] > 0.22) & (x[v] < 0.36))]
        p[near, 0] -= OFF / 2.6
        moved += len(near)

if moved:
    acc = g["accessors"][prim["attributes"]["POSITION"]]
    assert "max" not in acc or p[:, 1].max() <= acc["max"][1] + 1e-6
    data[start:start + count * 4] = p.astype("<f4").tobytes()
    open(PATH, "wb").write(data)
print("moved %d vertices" % moved)
