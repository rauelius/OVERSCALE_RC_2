"""Stone, brick and cobble grain for the wall, building and paving shaders (Dec 9, 2026; textures job 2).

    python3 tools/make_wall_textures.py <folder with the unzipped Poly Haven gltf zips> assets/textures

From Rauel's Poly Haven downloads (CC0, 4K): Stone Brick Wall 001, Medieval
Blocks 03, Medieval Red Brick, Yellow Bricks, Cobblestone Floor 001; at
1024 px (phones get 512 from the Android build's cap; Q11). Like the mud
(tools/make_ground_textures.py):

- <name>_mat.png: R = the colour map as grey, evened out and centred on 50%
  (the shaders multiply it into each wall's or building's own colour, x2:
  Q5/Q9); G = a height guess (dark = the joints); B = roughness.
- <name>_nrm.png: the OpenGL normal map.

Names in the game: stone_grey (stone_brick_wall_001, castles, Q6),
stone_blocks (medieval_blocks_03, the other block walls), brick_red
(medieval_red_brick), brick_yellow (yellow_bricks), cobble
(cobblestone_floor_001).
"""
import glob, os, sys
import numpy as np
import cv2

SRC, OUT = sys.argv[1], sys.argv[2]
SIZE = 1024
SETS = {
    "stone_grey": "stone_brick_wall_001",
    "stone_blocks": "medieval_blocks_03",
    "brick_red": "medieval_red_brick",
    "brick_yellow": "yellow_bricks",
    "cobble": "cobblestone_floor_001",
}


def find(stem, kind):
    hits = glob.glob(os.path.join(SRC, "**", "%s_%s_*.jpg" % (stem, kind)), recursive=True)
    return hits[0] if hits else None


def load(p, flags=cv2.IMREAD_COLOR):
    im = cv2.imread(p, flags)
    return cv2.resize(im, (SIZE, SIZE), interpolation=cv2.INTER_AREA)


def wrap_blur(a, s):
    pad = int(s * 3) + 1
    big = cv2.copyMakeBorder(a, pad, pad, pad, pad, cv2.BORDER_WRAP)
    return cv2.GaussianBlur(big, (0, 0), s)[pad:-pad, pad:-pad]


for name, stem in SETS.items():
    col = load(find(stem, "diff"))
    g = cv2.cvtColor(col, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0
    # Evened out (big light/dark patches removed, so it repeats quietly)
    # and centred on 50%.
    even = g / np.maximum(wrap_blur(g, 64), 1e-3) * 0.5
    grain = np.clip(0.5 + (even - 0.5) * 1.0, 0, 1)
    height = np.clip((g - wrap_blur(g, 24)) * 2.5 + 0.5, 0, 1)
    rp = find(stem, "rough")
    if rp:
        rough = load(rp, cv2.IMREAD_GRAYSCALE).astype(np.float32) / 255.0
    else:
        arm = load(find(stem, "arm"))           # (B ao? no: R = AO, G = rough, B = metal; BGR here)
        rough = arm[..., 1].astype(np.float32) / 255.0
        ao = arm[..., 2].astype(np.float32) / 255.0
        height = np.clip(height * 0.5 + ao * 0.5, 0, 1)
    mat = np.dstack([rough, height, grain])      # (BGR order for cv2: B, G, R)
    cv2.imwrite(os.path.join(OUT, name + "_mat.png"), (mat * 255 + 0.5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    cv2.imwrite(os.path.join(OUT, name + "_nrm.png"), load(find(stem, "nor_gl")), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print("%s: grain mean %.3f, rough mean %.2f, edge %.3f vs inside %.3f" % (
        name, grain.mean(), rough.mean(), np.abs(grain[:, 0] - grain[:, -1]).mean(), np.abs(np.diff(grain, axis=1)).mean()))
