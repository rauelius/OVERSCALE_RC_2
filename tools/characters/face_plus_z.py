"""Make a MakeHuman character GLB face +Z (the glTF / Godot humanoid convention).

usage: python3 tools/characters/face_plus_z.py <in.glb> <out.glb>

ChatGPT's character exports face -Z (our car convention) by giving the root
node a 180-degree turn about Y. Godot's humanoid retargeting assumes +Z is
forward, so with the turn every forward bend in a library clip played as a
backward bend (heads tipped back, torsos leaning back). This removes only
that root rotation; meshes, skin weights, rig and clips are untouched.
Game code that wants a character to face -Z can turn its node 180 degrees.
"""
import json
import struct
import sys

src, dst = sys.argv[1:3]
b = open(src, "rb").read()
magic, ver, _ = struct.unpack("<III", b[:12])
jlen, jtype = struct.unpack("<II", b[12:20])
j = json.loads(b[20:20 + jlen])
rest = b[20 + jlen:]
changed = []
for i in j["scenes"][0]["nodes"]:
    nd = j["nodes"][i]
    r = nd.get("rotation")
    if r and abs(abs(r[1]) - 1.0) < 1e-4 and abs(r[0]) < 1e-4 and abs(r[2]) < 1e-4:
        del nd["rotation"]
        changed.append(nd["name"])
if not changed:
    sys.exit("no 180-degree root turn found in " + src)
js = json.dumps(j, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
out = struct.pack("<II", len(js), jtype) + js + rest
open(dst, "wb").write(struct.pack("<III", magic, ver, 12 + len(out)) + out)
print("now faces +Z:", dst, changed)
