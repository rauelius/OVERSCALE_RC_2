#!/usr/bin/env python3
"""Music Mode: each song's highway surface (Oct 16, 2026; Rauel's option C).

Reads every racing track scene (scenes/tracks/*.tscn), finds the song it
plays (`music_track`) and its main road (the race manager's `main_route`, a
RoadPath), and writes that road's look to assets/rhythm/surfaces.json:

    {"race": {"style": 0, "asphalt_tint": [r, g, b], "asphalt_gain": 1.0,
              "hazard": [r, g, b], "hazard_b": [r, g, b],
              "kerb": [r, g, b], "from": "backyard_canyon"}, ...}

`style` is the road shader's style (shaders/road.gdshader), the one used
for the most length of the main road. Songs from Battlesville, WheelBall,
Basher Park and the menus aren't on a track; scripts/rhythm/rhythm_surface.gd
picks theirs by hand. Run again whenever a track's road changes:

    python3 tools/rhythm/make_surfaces.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "rhythm", "surfaces.json")
SURFACE_STYLE = {"0": 0, "1": 1, "2": 2, "3": 4}   # RoadPath.Surface -> shader style


def color(text, default):
    if text is None:
        return default
    nums = [float(x) for x in re.findall(r"-?[\d.]+(?:e-?\d+)?", text)]
    return [round(n, 4) for n in nums[:3]] if len(nums) >= 3 else default


def node_blocks(text):
    """name -> (header, body) for every [node ...] block."""
    blocks = {}
    parts = re.split(r"(?m)^(?=\[)", text)
    for p in parts:
        m = re.match(r'\[node name="([^"]+)"([^\]]*)\]', p)
        if not m:
            continue
        name = m.group(1)
        pm = re.search(r'parent="([^"]*)"', m.group(2))
        parent = pm.group(1) if pm else None
        path = name if parent in (None, ".") else parent + "/" + name
        if parent is None:
            path = "."
        blocks[path] = p
    return blocks


def prop(block, key):
    m = re.search(r"(?m)^%s = (.+)$" % re.escape(key), block)
    return m.group(1).strip() if m else None


def main():
    out = {}
    tracks = sorted(f for f in os.listdir(os.path.join(ROOT, "scenes", "tracks")) if f.endswith(".tscn"))
    for f in tracks:
        text = open(os.path.join(ROOT, "scenes", "tracks", f), encoding="utf-8").read()
        song = re.search(r'(?m)^music_track = "([^"]+)"', text)
        route = re.search(r'(?m)^main_route = NodePath\("([^"]+)"\)', text)
        if not route:
            print("skip %s (no main_route)" % f)
            continue
        # The race manager's own default when a track doesn't set it.
        song_id = song.group(1) if song else "race"
        blocks = node_blocks(text)
        road = blocks.get(re.sub(r"^(\.\./)+", "", route.group(1)))
        if road is None:
            print("skip %s (main_route %s not found)" % (f, route.group(1)))
            continue
        default = SURFACE_STYLE.get(prop(road, "surface") or "0", 0)
        styles = prop(road, "point_styles")
        counts = {}
        if styles:
            vals = [int(v) for v in re.findall(r"-?\d+", styles.split("(", 1)[1])]
            for v in vals:
                s = default if v < 0 else v
                counts[s] = counts.get(s, 0) + 1
        style = max(counts, key=counts.get) if counts else default
        entry = {
            "style": style,
            "asphalt_tint": color(prop(road, "asphalt_tint"), [1, 1, 1]),
            "asphalt_gain": float(prop(road, "asphalt_gain") or 1.0),
            "hazard": color(prop(road, "edge_a"), [1.0, 0.78, 0.1]),
            "hazard_b": color(prop(road, "edge_b"), [0.05, 0.05, 0.05]),
            "kerb": color(prop(road, "barrier_b"), [0.92, 0.32, 0.14]),
            "from": f[:-5],
        }
        out[song_id] = entry
        print("%-12s %-22s style %2d" % (song_id, f[:-5], style))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump(out, fh, indent=1, sort_keys=True)
        fh.write("\n")
    print("%d songs -> %s" % (len(out), os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
