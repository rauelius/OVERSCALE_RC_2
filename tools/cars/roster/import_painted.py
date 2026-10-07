"""Install Rauel's painted shells (Oct 7) as the roster cars.

Usage: python3 import_painted.py <Part1_Reference_Paint dir> <out dir> [id ...]

Each painted shell is already game-ready: one "Body" mesh with named
materials (Paint, Paint_Secondary, Glass, Trim, Grille, Chrome, Headlights,
TailLights, Indicators, Accent), in the same frame as the original body
(length 1, ground at y = 0, front toward -Z). This copies the reference-paint
GLB and adds four empty Hub_FL/FR/RL/RR nodes at the old wheel centres (node
scale = old wheel radius) for the game's RC rig (scripts/rc_rig.gd).

The three colour options only differ in the Paint material's colour, so the
game keeps one model per car and recolours Paint (Palette.csv -> cars.json
"paints"; the in-game garage swatches recolour it too).
"""
import sys, os, json, struct, csv

HERE = os.path.dirname(os.path.abspath(__file__))
src, out = sys.argv[1], sys.argv[2]
only = set(sys.argv[3:])
cfg_path = os.path.join(HERE, "cars.json")
cfg = json.load(open(cfg_path))


def read_glb(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[20 + n:]


def write_glb(path, j, rest):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    body = struct.pack("<I", len(js)) + b"JSON" + js + rest
    open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)


# Palette.csv: Car, main, alternate 2, alternate 3, secondary style
palette = {}
with open(os.path.join(src, "Palette.csv"), encoding="utf-8-sig") as f:
    for row in csv.DictReader(f):
        palette[row["Car"].strip()] = [row["Main body color"], row["Alternate 2 body color"], row["Alternate 3 body color"]]

for c in cfg["cars"]:
    name = c["file"].split("/", 1)[1]
    c["paints"] = palette[name]
    if only and c["id"] not in only:
        continue
    j, rest = read_glb(os.path.join(src, "01 - Reference Paint", name + ".glb"))
    h = c["hub"]
    scene = j["scenes"][j.get("scene", 0)]
    for key, sx, axle in (("FL", -1, h["front"]), ("FR", 1, h["front"]), ("RL", -1, h["rear"]), ("RR", 1, h["rear"])):
        z, y, r = axle
        j["nodes"].append({"name": "Hub_" + key, "translation": [sx * h["x"], y, z], "scale": [r, r, r]})
        scene["nodes"].append(len(j["nodes"]) - 1)
    write_glb(os.path.join(out, c["id"] + ".glb"), j, rest)
    print(c["id"], "ok", c["paints"])

txt = json.dumps(cfg, indent=1)
import re
txt = re.sub(r'\n  +', ' ', txt).replace('{ "', '{"').replace(' }', '}').replace('[ ', '[').replace(' ]', ']')
txt = txt.replace('"cars": [ {"id"', '"cars": [\n  {"id"').replace('}, {"id"', '},\n  {"id"').replace('}]}', '}\n ]\n}\n')
open(cfg_path, "w").write(txt)
