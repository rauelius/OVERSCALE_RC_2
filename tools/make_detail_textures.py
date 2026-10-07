"""Turn Poly Haven surface textures into the game's detail maps (Oct 7, 2026).

    python3 tools/make_detail_textures.py <folder of unzipped *_1k.blend.zip> assets/textures name...

For each surface: <name>_detail.png, the colour map as greyscale, evened out
(big blotches removed) and centred on 50% grey, so a shader can multiply it
into its own colour (x2) and keep the game's palette; and <name>_nrm.png,
the OpenGL normal map as an 8-bit PNG (needs ffmpeg for the EXR).
Poly Haven, CC0.
"""
import os, sys, subprocess
import numpy as np
from PIL import Image, ImageFilter

SRC, OUT, NAMES = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(OUT, exist_ok=True)
for name in NAMES:
    tex = os.path.join(SRC, name + "_1k", "textures")
    stem = name.replace("_1k", "")
    diff = Image.open(os.path.join(tex, stem + "_diff_1k.jpg")).convert("L")
    a = np.asarray(diff, dtype=np.float32) / 255.0
    # Even out: divide by a heavy blur (keeps the grain, drops big patches).
    blur = np.asarray(diff.filter(ImageFilter.GaussianBlur(48)), dtype=np.float32) / 255.0
    flat = a / np.maximum(blur, 0.05)
    flat = 0.5 + (flat - flat.mean()) * 0.5 / max(flat.std() * 2.5, 1e-3)   # +-2.5 sd -> 0..1
    Image.fromarray((np.clip(flat, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, stem + "_detail.png"))
    nrm = os.path.join(tex, stem + "_nor_gl_1k.exr")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", nrm, "-pix_fmt", "rgb24", os.path.join(OUT, stem + "_nrm.png")], check=True)
    print(stem, "ok")
