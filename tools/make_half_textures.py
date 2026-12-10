#!/usr/bin/env python3
"""(Dec 10, 2026; RC 2 ground and walls, Rauel's answer Q22.)
Half-size (512 px) copies of ORC's ground, grass, stone, brick and cobble
pictures, "name_half.png" next to each one. Phone-Class and Entry Phone load
these (scripts/ground_look.gd, GroundLook.pic); PC loads the full 1024 ones.

_mat pictures are shrunk as they are (R grain, G height, B roughness: plain
averaging is right for all three). _nrm pictures are normal maps: shrunk, then
each pixel's vector is made length 1 again.

    python3 tools/make_half_textures.py
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "..", "assets", "textures")
NAMES = ["ground_mud", "ground_dirt", "ground_gravel", "grass_green", "grass_dry", "grass_dark",
         "stone_blocks", "stone_grey", "brick_red", "brick_yellow", "cobble"]


def half(path, normal):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    out = im.resize((w // 2, h // 2), Image.LANCZOS)
    if normal:
        a = np.asarray(out).astype(np.float32) / 255.0 * 2.0 - 1.0
        n = np.linalg.norm(a, axis=2, keepdims=True)
        a = a / np.maximum(n, 1e-6)
        out = Image.fromarray(np.clip((a * 0.5 + 0.5) * 255.0 + 0.5, 0, 255).astype(np.uint8), "RGB")
    return out


def main():
    n = 0
    for name in NAMES:
        for kind in ("mat", "nrm"):
            src = os.path.join(TEX, "%s_%s.png" % (name, kind))
            if not os.path.exists(src):
                print("missing", src)
                sys.exit(1)
            dst = os.path.join(TEX, "%s_%s_half.png" % (name, kind))
            half(src, kind == "nrm").save(dst)
            n += 1
    print("wrote", n, "half-size pictures")


if __name__ == "__main__":
    main()
