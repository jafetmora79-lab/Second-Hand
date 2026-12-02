"""Slims the revolver model's flanks (y, its thickness) to 80%: the Meshy original is a slab, a real revolver's frame is narrow and its drum shows
proud of the frame on both sides. The unthinned model is kept at art_src/frontier/revolver_full_thickness.glb; this always starts from it.
    python tools/frontier/thin_revolver.py [factor]"""
import json, os, struct, sys
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
k = float(sys.argv[1]) if len(sys.argv) > 1 else 0.8
d = bytearray(open(os.path.join(ROOT, "art_src", "frontier", "revolver_full_thickness.glb"), "rb").read())
jl = struct.unpack("<I", d[12:16])[0]
j = json.loads(bytes(d[20:20 + jl]))
bin0 = 20 + jl + 8
def view(i):
    v = j["bufferViews"][j["accessors"][i]["bufferView"]]
    return bin0 + v.get("byteOffset", 0), j["accessors"][i]["count"]
o, n = view(0)
P = np.frombuffer(bytes(d[o:o + n * 12]), np.float32).reshape(n, 3).copy()
P[:, 1] *= k
d[o:o + n * 12] = P.tobytes()
o, n = view(1)
N = np.frombuffer(bytes(d[o:o + n * 12]), np.float32).reshape(n, 3).copy()
N[:, 1] /= k
N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
d[o:o + n * 12] = N.astype(np.float32).tobytes()
j["accessors"][0]["min"] = [float(x) for x in P.min(0)]
j["accessors"][0]["max"] = [float(x) for x in P.max(0)]
# the json chunk keeps its length (same digits, padded with spaces)
js = json.dumps(j, separators=(",", ":")).encode()
js = js + b" " * (jl - len(js)) if len(js) <= jl else None
assert js is not None, "json grew"
d[20:20 + jl] = js
open(os.path.join(ROOT, "assets", "frontier", "revolver", "revolver.glb"), "wb").write(bytes(d))
print("thinned to", k, P.min(0), P.max(0))
