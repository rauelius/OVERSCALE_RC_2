#!/usr/bin/env python3
"""Music Mode stage performers (Oct 18): cuts a driver's guitar animation
packs into the atlas the stage plays.

  python3 tools/rhythm/cut_performers.py <driver id> <pack.zip> [<pack.zip> ...]

The packs are ChatGPT's animation batches (Assets3 animation-packs/<name>/,
the generation record: keep the zips there, copy only this tool's output into
the game). Each zip has one 1536 x 1024 transparent sheet per move and a
moves.json. The packs spell moves.json differently (move / name, frames /
frame_count, file / image, grid as a list or {columns, rows}, loop / loops,
beat_frames / contact_frames / event_frames / events, frame rectangles or not); all are read.

Writes assets/rhythm/performers/<driver>.webp (one row per move, frames
left to right, each CELL, the floor on ANCHOR.y) and <driver>.json (per
move: row, frames, loop, fps, hits = the 0-based frames where the pick
strikes / the beat lands), then regenerates scripts/rhythm/rhythm_performer_data.gd
from every .json there (the game reads that: scripts are always exported,
so no export filter is needed). COLORS: each performer's light colour. Within a move the frames keep their drawn
positions (so jumps keep their lift); each move is lined up on the floor and
on its feet, and scaled so the body is the same size in every move
(MOVE_SCALE fixes moves drawn smaller).
"""
import io
import json
import os
import sys
import zipfile

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "rhythm", "performers")
MOVES = ["guitar_idle", "guitar_strum", "guitar_accent", "guitar_miss", "guitar_boost",
         "guitar_solo", "guitar_hype", "guitar_walk_on", "guitar_win", "guitar_fail"]
STANDING = 236.0              # standing height in the atlas, pixels
CELL = (360, 300)
ANCHOR = (150, 290)           # where the feet sit in a cell
## Moves drawn smaller than the rest (measured against the strum, Oct 18).
MOVE_SCALE = {
    "tabitha": {"guitar_accent": 1.10, "guitar_boost": 1.06, "guitar_win": 1.05},
    "samantha": {"guitar_boost": 1.10, "guitar_win": 1.11},   # (the Oct 18 crystal-guitar set)
}


def read_packs(zips):
    """{move: (sheet Image, entry, top-level json)} from every zip."""
    out = {}
    for z in zips:
        zf = zipfile.ZipFile(z)
        names = zf.namelist()
        mj = [n for n in names if n.endswith("moves.json") and "originals" not in n]
        for m in mj:
            base = os.path.dirname(m)
            top = json.loads(zf.read(m))
            for e in top["moves"]:
                name = e.get("move") or e.get("name")
                f = e.get("file") or e.get("image")
                path = (base + "/" if base else "") + f
                if path not in names:
                    continue
                out[name] = (Image.open(io.BytesIO(zf.read(path))).convert("RGBA"), e, top)
    return out


def count_of(e):
    """Frames in a move: frames / frame_count (Tyrone's pack, Oct 18, has
    "frames" as a list of per-frame boxes and the count in frame_count)."""
    f = e.get("frames")
    if isinstance(f, list):
        return len(f) if not e.get("frame_count") else int(e["frame_count"])
    return int(f or e.get("frame_count"))


def grid_of(e):
    g = e.get("grid")
    if isinstance(g, dict):
        return int(g["columns"]), int(g["rows"])
    if isinstance(g, list):
        return int(g[0]), int(g[1])
    return int(e["grid_columns"]), int(e["grid_rows"])


def rects(im, e):
    n = count_of(e)
    for key in ("frame_rectangles", "frame_rects", "cell_rects"):
        r = e.get(key)
        if isinstance(r, list) and len(r) >= n and isinstance(r[0], list) and len(r[0]) == 4:
            return [tuple(int(v) for v in x) for x in r[:n]]
    cols, rows = grid_of(e)
    out = []
    for i in range(n):
        c, r = i % cols, i // cols
        out.append((round(c * im.width / cols), round(r * im.height / rows),
                    round((c + 1) * im.width / cols), round((r + 1) * im.height / rows)))
    return out


## Hit frames set by hand (0-based) where a pack marks more than the
## downstrokes: Tyrone's strum marks the up-strokes too (2, 4, 6, 8); the
## band puts the downstrokes (2 and 6) on the beat, like everyone else's.
HITS = {
    "tyrone": {"guitar_strum": [1, 5]},
    "vincenzo": {"guitar_strum": [1, 5]},   # (his pack marks 2, 4, 6, 8; downstrokes 2 and 6)
    "casandra": {"guitar_strum": [2, 5]},   # (her pack: one downstroke, 3, and the upstroke, 6: both on beats)
    # (Oct 26) Amelia's bee-costume pack marks beat_frames, which hits_of
    # doesn't read: the art studio's beats (claude/orc-amelia-bee-instruments-delivered.md).
    "amelia": {"guitar_idle": [0, 4], "guitar_strum": [0, 4], "guitar_accent": [2], "guitar_solo": [0, 6], "guitar_hype": [5]},
}


def hits_of(e):
    """0-based frames where the pick hits / the beat lands."""
    raw = e.get("events")
    # Wilson's pack (Oct 18): {"string_contact": [2, 5, 7]}.
    if isinstance(raw, dict):
        for k, v in raw.items():
            if isinstance(v, list) and v and any(w in k for w in ("down", "strum", "contact", "pick", "beat")):
                return sorted(int(f) - 1 for f in v)
        for v in raw.values():
            if isinstance(v, list) and v:
                return sorted(int(f) - 1 for f in v)
    evs = [ev for ev in (raw or []) if isinstance(ev, dict)]
    def frames_of(ev):
        if ev.get("frames"):
            return [int(f) for f in ev["frames"]]
        if ev.get("frame") is not None:   # (Casandra's pack: one event per beat)
            return [int(ev["frame"])]
        return []
    for words in (("down", "hard_strum", "pick"),):
        got = [f for ev in evs if any(w in str(ev.get("type", "")) for w in words) for f in frames_of(ev)]
        if got:
            return sorted(f - 1 for f in got)
    for key in ("beat_frames", "contact_frames", "event_frames"):   # (event_frames: Chase's pack, Oct 18)
        v = e.get(key)
        if v:
            return sorted(int(f) - 1 for f in v)
    got = [f for ev in evs for f in frames_of(ev)]
    return sorted(f - 1 for f in got)


def figure(cell):
    """The cell's alpha with specks removed, and the main figure's mask."""
    a = cell[..., 3] > 40
    lab, n = ndimage.label(a)
    if n == 0:
        return cell, a
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= 40])
    out = cell.copy()
    out[..., 3] = np.where(ndimage.binary_dilation(keep, iterations=2), out[..., 3], 0)
    return out, keep


def feet(mask):
    """Bottom y of the figure and the x centre of its lowest rows."""
    ys = np.nonzero(mask.any(1))[0]
    bot = int(ys.max())
    band = mask[max(bot - 14, 0): bot + 1]
    xs = np.nonzero(band.any(0))[0]
    return bot, float(xs.mean()), int(ys.max() - ys.min())


def build(driver, zips):
    packs = read_packs(zips)
    missing = [m for m in MOVES if m not in packs]
    if missing:
        sys.exit("%s: missing moves %s" % (driver, missing))
    # The body's size: the strum's median height.
    im, e, _ = packs["guitar_strum"]
    hs = []
    for r in rects(im, e):
        _, m = figure(np.array(im.crop(r)))
        hs.append(feet(m)[2])
    base = STANDING / float(np.median(hs))
    cols = max(count_of(packs[m][1]) for m in MOVES)
    atlas = Image.new("RGBA", (CELL[0] * cols, CELL[1] * len(MOVES)), (0, 0, 0, 0))
    meta = {"driver": driver, "cell": list(CELL), "anchor": list(ANCHOR), "moves": {}}
    clipped = []
    for row, name in enumerate(MOVES):
        im, e, top = packs[name]
        s = base * MOVE_SCALE.get(driver, {}).get(name, 1.0)
        frames = []
        for r in rects(im, e):
            c, m = figure(np.array(im.crop(r)))
            frames.append((c, m))
        grounded = [feet(m) for _, m in frames if m.any()]
        floor = float(np.median([g[0] for g in grounded]))
        if name == "guitar_hype":
            # (A jump: half its frames are in the air, so the median floor sat
            # too high and the standing frames' feet fell out of the cell;
            # Snakes, Oct 18. The lowest feet are the floor.)
            floor = float(max(g[0] for g in grounded))
        cx = float(np.median([g[1] for g in grounded]))
        for i, (c, m) in enumerate(frames):
            img = Image.fromarray(c, "RGBA")
            img = img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)
            ox = round(ANCHOR[0] - cx * s)
            oy = round(ANCHOR[1] - floor * s)
            cell = Image.new("RGBA", CELL, (0, 0, 0, 0))
            cell.alpha_composite(img, dest=(max(ox, 0), max(oy, 0)), source=(max(-ox, 0), max(-oy, 0)))
            bb = img.getbbox()
            if bb and (bb[0] + ox < 0 or bb[1] + oy < 0 or bb[2] + ox > CELL[0] or bb[3] + oy > CELL[1]):
                clipped.append("%s %d" % (name, i + 1))
            atlas.alpha_composite(cell, dest=(i * CELL[0], row * CELL[1]))
        fps = e.get("suggested_fps") or e.get("recommended_fps") or e.get("fps") or top.get("fps_suggestion")
        if not fps and e.get("frame_duration_ms"):   # (Wilson's pack: 100 ms a frame)
            fps = 1000.0 / float(e["frame_duration_ms"])
        fps = fps or 8
        meta["moves"][name] = {"row": row, "frames": len(frames), "loop": bool(e.get("loop", e.get("loops", False))),
                               "fps": float(fps), "hits": HITS.get(driver, {}).get(name, hits_of(e))}
    os.makedirs(OUT, exist_ok=True)
    atlas.save(os.path.join(OUT, driver + ".webp"), quality=90, method=6)
    with open(os.path.join(OUT, driver + ".json"), "w") as f:
        json.dump(meta, f, indent=1)
    write_data()
    print("%s: scale %.3f, %d x %d atlas%s" % (driver, base, atlas.width, atlas.height,
          ("; clipped: " + ", ".join(clipped)) if clipped else ""))


## Each performer's own colour (the boost light show), from their look.
COLORS = {
    "amelia": "3fc7c0",    # teal guitar
    "tabitha": "d23c4b",   # dark red guitar
    "olivia": "8fd3ff",    # lab-coat white-blue
    "samantha": "ff9a3c",
    "chase": "4f8cff",     # blue (his car)
    "tyrone": "f2c230",    # yellow (his car)
    "anthony": "e0702a",   # burnt orange (his truck)
    "casandra": "b0306a",  # deep magenta (her car)
    "noah": "2f8cff",      # bright blue (his van)
    "snakes": "7fbf3f",    # snake green
    "vincenzo": "e03a3a",  # red (his car)
    "wilson": "3fae5f",    # green (his car)
}


def write_data():
    data = {}
    for f in sorted(os.listdir(OUT)):
        if f.endswith(".json"):
            m = json.load(open(os.path.join(OUT, f)))
            m["color"] = COLORS.get(m["driver"], "ffb050")
            data[m["driver"]] = m
    lines = ["extends RefCounted",
             "## Generated by tools/rhythm/cut_performers.py: don't edit by hand.",
             "## The stage performers whose art is in assets/rhythm/performers/.",
             "const DATA := " + json.dumps(data, indent=1).replace("true", "true").replace("false", "false"), ""]
    with open(os.path.join(ROOT, "scripts", "rhythm", "rhythm_performer_data.gd"), "w") as fh:
        fh.write("\n".join(lines))


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    build(sys.argv[1], sys.argv[2:])
