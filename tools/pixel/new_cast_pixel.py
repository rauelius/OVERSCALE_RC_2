#!/usr/bin/env python3
"""Rauel's new drivers' pixel sprites into the game (Oct 29, 2026).

  python3 tools/pixel/new_cast_pixel.py <Assets3 overscale-rc/game/pixel>

For each new driver (thenny, eliza, shen, lucius_jozi, saint_germain,
vice_dean): packs the art studio's frames (<id>/frames/<move>_NN.png, 112 x
112, feet on row 109; <id>/moves.json gives frames, fps and loop per move)
into assets/pixel/<id>.png (16 across, feet moved to the game's row 99) and
writes their entry in scripts/ui/pixel_data.gd. They have the 12 core moves
(idle, talk, walk, run, jump, the victories and defeats, the good-sport
claps); the instruments and dances come later (Rauel: only when asked), and
PixelActor.current_look keeps those acts away until then.
"""
import json
import os
import sys

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DATA = os.path.join(ROOT, "scripts", "ui", "pixel_data.gd")
CELL, COLS, FEET_Y = 112, 16, 99
IDS = ["thenny", "eliza", "shen", "lucius_jozi", "saint_germain", "vice_dean",
       # (Nov 9) Winona, Grey and Mr. E (all 62 moves), and Rob-E, who stands
       # beside Mr. E (his own 7 moves); the six above got their instruments
       # and dances the same day.
       "winona", "grey", "mr_e", "rob_e"]


def main():
    src = sys.argv[1]
    text = open(DATA).read()
    head, body = text.split("const DATA := ", 1)
    data = json.loads(body)
    for did in IDS:
        meta = json.load(open(os.path.join(src, did, "moves.json")))
        shift = FEET_Y - int(meta.get("feet_y", 109))
        frames = []
        entry = {}
        for m in meta["moves"]:
            start = len(frames)
            for i in range(int(m["frames"])):
                f = Image.open(os.path.join(src, did, "frames", "%s_%02d.png" % (m["name"], i + 1))).convert("RGBA")
                cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                cell.alpha_composite(f, (0, shift)) if shift >= 0 else cell.alpha_composite(f.crop((0, -shift, CELL, CELL)), (0, 0))
                frames.append(cell)
            entry[m["name"]] = {"start": start, "frames": int(m["frames"]), "fps": float(m["fps"]), "loop": bool(m["loop"])}
        rows = (len(frames) + COLS - 1) // COLS
        out = Image.new("RGBA", (COLS * CELL, rows * CELL), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            out.alpha_composite(f, ((i % COLS) * CELL, (i // COLS) * CELL))
        out.save(os.path.join(ROOT, "assets", "pixel", did + ".png"), optimize=True)
        data[did] = entry
        print(did, len(frames), "frames,", len(entry), "moves")
    open(DATA, "w").write(head + "const DATA := " + json.dumps(data, indent=1) + "\n")


main()
