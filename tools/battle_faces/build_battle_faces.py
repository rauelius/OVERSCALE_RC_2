#!/usr/bin/env python3
"""Battlesville face portraits (Oct 17): turns each driver's two generated
expression sheets into the atlas the game plays.

  python3 tools/battle_faces/build_battle_faces.py <src dir> [driver ...]

<src dir> holds <driver>_a.png (rows: idle, got hit, hit an enemy) and
<driver>_b.png (rows: picked up an item, won the match, lost a life), each a
4 x 3 grid on solid magenta (#FF00FF) or flat light grey (the prompts are in
the "Battlesville Portrait Sheets" doc; the sheets themselves live in the
Assets4 repo under ui/battlesville-faces/).

For every driver it writes assets/ui/battle/faces/<driver>.webp: 4 columns
(the frames) x 6 rows (idle, got_hit, hit_enemy, pickup, win, lost_life),
each cell CELL wide and the HUD window's shape, the head lined up on the
same spot in every cell. What it does on the way:
  - removes the background (magenta: by how much magenta is in each pixel,
    then takes it back out of the edge colour; grey: flood fill from the
    border plus the light gaps shut in by hair)
  - finds the grid (gaps between cells, else the even split)
  - scales every generator's cells to one size, then each driver by TUNE
    so the heads match, and lines each frame's head up on ANCHOR
  - tones down an orange cast (TUNE red / sat) so the GPT and Gemini sheets
    sit together
  - crops the HUD window (883 x 612 shape) round the head
Needs Python 3 with numpy, scipy and Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "battle", "faces")
DRIVERS = ["anthony", "olivia", "samantha", "tyrone", "tabitha", "casandra",
           "chase", "amelia", "vincenzo", "snakes", "wilson", "noah"]
ROWS = {"a": ["idle", "got_hit", "hit_enemy"], "b": ["pickup", "win", "lost_life"]}
NORM_W = 384                      # every sheet's cells are scaled to this width first
CANVAS = (460, 410)               # where the frames are lined up
ANCHOR = (230, 135)               # the head's anchor on that canvas
WIN_ASPECT = 883.0 / 612.0        # the HUD frame's window
CROP_W = 380                      # the window's width on the canvas
CROP_TOP = 100                    # how far above the anchor the window starts
CELL = (288, 200)                 # one frame in the atlas
## Per driver: scale (head size), red (multiplier on red, to take out an
## orange cast), sat (saturation), dx / dy (nudge the head, canvas pixels).
TUNE = {
    "amelia": {"scale": 1.12},
    "samantha": {"scale": 0.9},
    "casandra": {"scale": 0.9, "red": 0.97, "sat": 0.94},
    "snakes": {"scale": 0.94, "red": 0.93, "sat": 0.88},
    "anthony": {"red": 0.95, "sat": 0.9},
    "wilson": {"red": 0.96, "sat": 0.9},
    "noah": {"red": 0.97, "sat": 0.92},
    "chase": {"red": 0.98, "sat": 0.94},
    "vincenzo": {"red": 0.98, "sat": 0.94},
    "tabitha": {"sat": 0.95},
}


# ------------------------------------------------------------ keying

def key_magenta(rgb):
    f = rgb.astype(np.float32)
    bg = np.median(np.concatenate([f[:4].reshape(-1, 3), f[-4:].reshape(-1, 3)]), 0)
    mag = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]
    full = min(bg[0], bg[2]) - bg[1]
    k = np.clip((mag - 18) / (full * 0.82 - 18), 0, 1)
    alpha = 1 - k
    alpha[alpha < 0.04] = 0
    a3 = np.clip(alpha, 0.05, 1)[..., None]
    col = np.clip((f - k[..., None] * bg) / a3, 0, 255)
    m = np.clip(np.minimum(col[..., 0], col[..., 2]) - col[..., 1], 0, None)
    edge = alpha < 0.98
    col[..., 0] -= np.where(edge, m, 0)
    col[..., 2] -= np.where(edge, m, 0)
    return np.dstack([np.clip(col, 0, 255).astype(np.uint8), (alpha * 255).astype(np.uint8)])


def key_grey(rgb):
    a = rgb.astype(np.int16)
    bgc = np.array([a[2, 2], a[2, -3], a[-3, 2], a[-3, -3]]).mean(0)
    near = np.abs(a - bgc).max(-1) < 14
    lab, _ = ndimage.label(near)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    lum = a.mean(-1)
    sat = a.max(-1) - a.min(-1)
    light = (lum > 205) & (sat < 22) & ~bg
    lab3, n3 = ndimage.label(light)
    if n3:
        touch = np.unique(lab3[ndimage.binary_dilation(bg, iterations=2) & light])
        bg |= np.isin(lab3, [t for t in touch if t])
    skin = (sat > 45) & (lum > 120) & (a[..., 0] > a[..., 2] + 40)
    light = (lum > 215) & (sat < 26) & ~bg
    lab4, _ = ndimage.label(light)
    for i, sl in enumerate(ndimage.find_objects(lab4)):
        if sl is None:
            continue
        y0, y1 = max(sl[0].start - 4, 0), sl[0].stop + 4
        x0, x1 = max(sl[1].start - 4, 0), sl[1].stop + 4
        comp = lab4[y0:y1, x0:x1] == i + 1
        ring = ndimage.binary_dilation(comp, iterations=3) & ~comp
        if ring.sum() and skin[y0:y1, x0:x1][ring].mean() < 0.08:
            bg[y0:y1, x0:x1] |= comp
    fg = ndimage.binary_opening(~bg, iterations=1)
    core = ndimage.binary_erosion(fg, iterations=2)
    f = rgb.astype(np.float32)
    edge_a = np.clip((bgc.mean() - f.mean(-1)) / 120.0, 0, 1)
    edge_a = np.maximum(edge_a, np.clip((np.abs(f - bgc).max(-1) - 10) / 60.0, 0, 1))
    alpha = np.where(core, 1.0, np.where(fg, edge_a, 0.0))
    alpha = ndimage.gaussian_filter(alpha, 0.5) * ndimage.binary_dilation(fg, iterations=1)
    a3 = np.clip(alpha, 0.05, 1)[..., None]
    col = np.where(core[..., None], f, np.clip((f - (1 - a3) * bgc) / a3, 0, 255))
    return np.dstack([col.astype(np.uint8), (alpha * 255).astype(np.uint8)])


def splits(profile, n, length):
    cuts = [0]
    for k in range(1, n):
        guess = int(length * k / n)
        lo, hi = guess - length // (n * 4), guess + length // (n * 4)
        seg = profile[lo:hi]
        cuts.append(lo + int(np.argmin(seg)) if seg.min() <= 2 else guess)
    cuts.append(length)
    return cuts


def cells(path):
    rgb = np.array(Image.open(path).convert("RGB"))
    c = rgb[:4].reshape(-1, 3).astype(int).mean(0)
    rgba = key_magenta(rgb) if min(c[0], c[2]) - c[1] > 150 else key_grey(rgb)
    fg = rgba[..., 3] > 128
    h, w = fg.shape
    xs, ys = splits(fg.sum(0), 4, w), splits(fg.sum(1), 3, h)
    out = []
    for r in range(3):
        row = []
        for q in range(4):
            im = Image.fromarray(rgba[ys[r]:ys[r + 1], xs[q]:xs[q + 1]], "RGBA")
            k = NORM_W / im.width
            row.append(im.resize((NORM_W, round(im.height * k)), Image.LANCZOS))
        out.append(row)
    return out


def head_anchor(im):
    a = np.array(im)[..., 3] > 128
    lab, n = ndimage.label(a)
    if n == 0:
        return np.array([im.width / 2, im.height / 2])
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    body = lab == (1 + int(np.argmax(sizes)))
    top = np.where(body.any(1))[0][0]
    band = body[top: top + int(im.height * 0.45)]
    ys, xs = np.nonzero(band)
    keep = np.abs(xs - np.median(xs)) < im.width * 0.28
    return np.array([xs[keep].mean(), top + ys[keep].mean()])


def grade(im, t):
    red, sat = t.get("red", 1.0), t.get("sat", 1.0)
    if red == 1.0 and sat == 1.0:
        return im
    r, g, b, a = im.split()
    if red != 1.0:
        r = r.point(lambda v: int(v * red))
    rgb = Image.merge("RGB", (r, g, b))
    if sat != 1.0:
        rgb = ImageEnhance.Color(rgb).enhance(sat)
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def build(src, driver):
    t = TUNE.get(driver, {})
    s = t.get("scale", 1.0)
    atlas = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 6), (0, 0, 0, 0))
    crop_h = round(CROP_W / WIN_ASPECT)
    row_i = 0
    for sheet in ("a", "b"):
        grid = cells(os.path.join(src, "%s_%s.png" % (driver, sheet)))
        for r in range(3):
            for q, im in enumerate(grid[r]):
                im = grade(im, t)
                anc = head_anchor(im)
                if s != 1.0:
                    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
                    anc = anc * s
                canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
                ox = round(ANCHOR[0] + t.get("dx", 0) - anc[0])
                oy = round(ANCHOR[1] + t.get("dy", 0) - anc[1])
                canvas.alpha_composite(im, dest=(max(ox, 0), max(oy, 0)),
                                       source=(max(-ox, 0), max(-oy, 0)))
                x0 = ANCHOR[0] - CROP_W // 2
                y0 = ANCHOR[1] - CROP_TOP
                frame = canvas.crop((x0, y0, x0 + CROP_W, y0 + crop_h)).resize(CELL, Image.LANCZOS)
                atlas.alpha_composite(frame, dest=(q * CELL[0], row_i * CELL[1]))
            row_i += 1
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, driver + ".webp")
    atlas.save(path, quality=92, method=6)
    return path


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for d in (sys.argv[2:] or DRIVERS):
        print(build(sys.argv[1], d))
