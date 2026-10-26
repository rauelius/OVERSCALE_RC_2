#!/usr/bin/env python3
"""Amelia's pixel sprite in her bee costume (Oct 26, 2026; Rauel: use her
Hard Hittin frames for the drivers page, driver select and the results).

  python3 tools/pixel/amelia_bee_pixel.py <Assets3 hard-hittin/knights/amelia/set> [<bee instruments folder>]

Rebuilds assets/pixel/amelia.png and her entry in scripts/ui/pixel_data.gd:
the moves in MAP come from her Hard Hittin bee set (112 x 112 frames, feet
on row 109, moved up to the game's row 99). (Oct 26, later) The instruments
and the Music Mode dances come from her bee pixel set (Assets3
animation-packs/amelia/amelia-bee-pixel-instruments.zip, unzipped; the same
frame format), keeping the game's fps and loop for each move. Run it after tools/pixel/cut_pixel_sets.py, which would put her
old set back.
"""
import json
import os
import re
import sys

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SHEET = os.path.join(ROOT, "assets", "pixel", "amelia.png")
DATA = os.path.join(ROOT, "scripts", "ui", "pixel_data.gd")
CELL, COLS, FEET_Y, HH_FEET = 112, 16, 99, 109
# game move -> (Hard Hittin move, frames to take (None = all), loop)
MAP = {
    "victory": ("victory", None, False),
    "victory_2": ("victory_front", None, True),
    "victory_dance": ("victory_dance", None, True),
    "defeat": ("knocked_out", [0, 1, 2, 3], False),   # (down to sitting, dazed)
    "defeat_2": ("knocked_out", [3], True),            # (sitting, held)
    "good_sport_clap": ("talk", None, True),
    "good_sport_thumbs": ("idle", None, True),
    "idle": ("idle", None, True),
    "walk": ("walk", None, True),
    "run": ("run", None, True),
    "jump": ("jump", None, False),
    "talk": ("talk", None, True),
}


def main():
    hh = sys.argv[1]
    inst = sys.argv[2] if len(sys.argv) > 2 else ""
    inst_moves = {}
    if inst:
        inst_moves = {m["name"]: m for m in json.load(open(os.path.join(inst, "moves.json")))["moves"]}
    hh_moves = json.load(open(os.path.join(hh, "moves.json")))["moves"]
    text = open(DATA).read()
    head, body = text.split("const DATA := ", 1)
    data = json.loads(body)
    old = data["amelia"]
    sheet = Image.open(SHEET).convert("RGBA")
    frames = []
    entry = {}
    for move, m in old.items():
        start = len(frames)
        if move in MAP:
            src, pick, loop = MAP[move]
            info = hh_moves[src]
            names = ["%s_%02d.png" % (src, i + 1) for i in range(int(info["frames"]))]
            if pick:
                names = [names[i] for i in pick]
            for n in names:
                f = Image.open(os.path.join(hh, "frames", n)).convert("RGBA")
                cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                cell.alpha_composite(f, (0, FEET_Y - HH_FEET))
                frames.append(cell)
            entry[move] = {"start": start, "frames": len(names), "fps": float(info["fps"]), "loop": loop}
        elif move in inst_moves:
            for i in range(int(inst_moves[move]["frames"])):
                f = Image.open(os.path.join(inst, "frames", "%s_%02d.png" % (move, i + 1))).convert("RGBA")
                cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                cell.alpha_composite(f, (0, FEET_Y - HH_FEET))
                frames.append(cell)
            entry[move] = dict(m, start=start, frames=int(inst_moves[move]["frames"]))
        else:
            for k in range(m["frames"]):
                i = m["start"] + k
                frames.append(sheet.crop(((i % COLS) * CELL, (i // COLS) * CELL, (i % COLS + 1) * CELL, (i // COLS + 1) * CELL)))
            entry[move] = dict(m, start=start)
    rows = (len(frames) + COLS - 1) // COLS
    out = Image.new("RGBA", (COLS * CELL, rows * CELL), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, ((i % COLS) * CELL, (i // COLS) * CELL))
    out.save(SHEET, optimize=True)
    data["amelia"] = entry
    open(DATA, "w").write(head + "const DATA := " + json.dumps(data, indent=1) + "\n")
    print(len(frames), "frames")


main()
