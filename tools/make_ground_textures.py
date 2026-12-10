"""Mud, dirt and gravel maps for the road and dirt-floor shaders (Dec 8, 2026).

    python3 tools/make_ground_textures.py <folder with the unzipped Poly Haven textures/> assets/textures

From Rauel's Poly Haven downloads (CC0, 4K blend zips: Aerial Mud 1, Dirt
Floor, Forest Ground 04), at 1024 px (phones get 512 from the Android
build's texture cap):

- <name>_mat.png: R = the colour map as grey, evened out and centred on 50%
  (the shaders multiply it into each track's own colour, x2); G = height
  (0 = low: the ruts and dips where puddles sit); B = roughness.
- <name>_nrm.png: the OpenGL normal map, 8-bit (ffmpeg reads the EXR).

Names in the game: ground_mud (aerial_mud_1), ground_dirt (dirt_floor),
ground_gravel (forest_ground_04).
"""
import os, sys, subprocess, tempfile
import numpy as np
from PIL import Image, ImageFilter

SRC, OUT = sys.argv[1], sys.argv[2]
SIZE = 1024
SETS = {
    "ground_mud": "aerial_mud_1",
    "ground_dirt": "dirt_floor",
    "ground_gravel": "forest_ground_04",
}


def ff(src, dst, fmt):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-vf",
        "scale=%d:%d:flags=lanczos" % (SIZE, SIZE), "-pix_fmt", fmt, dst], check=True)


def grey(path):
    if path.endswith(".exr"):
        tmp = tempfile.mktemp(suffix=".png")
        ff(path, tmp, "gray")
        return Image.open(tmp).convert("L")
    im = Image.open(path)
    if im.mode.startswith("I"):
        # (16-bit height maps: stretch their own range to 8 bits first.)
        a = np.asarray(im, dtype=np.float32)
        lo, hi = a.min(), a.max()
        im = Image.fromarray(((a - lo) / max(hi - lo, 1.0) * 255).astype(np.uint8), "L")
    return im.convert("L").resize((SIZE, SIZE), Image.LANCZOS)


def even(img, blur, spread):
    """Big blotches out, the grain kept, centred on 0.5."""
    a = np.asarray(img, dtype=np.float32) / 255.0
    b = np.asarray(img.filter(ImageFilter.GaussianBlur(blur)), dtype=np.float32) / 255.0
    flat = a / np.maximum(b, 0.05)
    return 0.5 + (flat - flat.mean()) * 0.5 / max(flat.std() * spread, 1e-3)


def find(stem, kind):
    for ext in ("jpg", "png", "exr"):
        p = os.path.join(SRC, "%s_%s_4k.%s" % (stem, kind, ext))
        if os.path.exists(p):
            return p
    raise FileNotFoundError(stem + " " + kind)


os.makedirs(OUT, exist_ok=True)
for name, stem in SETS.items():
    det = even(grey(find(stem, "diff")), 40, 2.5)
    # Height: the photo's own displacement, the very broad slopes taken out
    # (so puddles sit in the ruts, not on one side of the picture), 0..1.
    h = grey(find(stem, "disp"))
    ha = np.asarray(h, dtype=np.float32) / 255.0
    hb = np.asarray(h.filter(ImageFilter.GaussianBlur(96)), dtype=np.float32) / 255.0
    hh = ha - hb
    lo, hi = np.percentile(hh, 1), np.percentile(hh, 99)
    hh = (hh - lo) / max(hi - lo, 1e-4)
    rough = np.asarray(grey(find(stem, "rough")), dtype=np.float32) / 255.0
    rgb = np.dstack([det, hh, rough])
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_mat.png"), optimize=True)
    ff(find(stem, "nor_gl"), os.path.join(OUT, name + "_nrm.png"), "rgb24")
    print(name, "ok")
