#!/usr/bin/env python3
"""Smaller full-screen pictures for the Android build (Nov 24, Rauel). Run it
on a copy of the game (the Android build tree), never on the repo: it
re-saves the pictures in place, smaller, same names and formats.

- Story and cinematic stills (Racing, BattlesVille, Wheel-Ball, Finale) and
  the credits' pictures: to fit 1280 x 720.
- The pre-cup vignettes' comic pages (pc_*, and Nov 24's BattlesVille bvg_*): 1920 x 1080 (StoryPlayer finds
  the panels on any page size).
- The level-select backgrounds (assets/ui/tracks/bg): 1600 wide (the pan
  still has room).
- Other menu art under assets/ui wider than 1280: 1280 wide. Left alone:
  the picture sheets cut into fixed cells (assets/ui/reactions, the boost
  sheet) and pixel art (assets/pixel is not under assets/ui).

  python3 -I tools/release/android_pictures.py <tree>
"""
import os
import sys

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
EXT = (".jpg", ".jpeg", ".png", ".webp")
STILLS = ("assets/story/", "assets/credits/")
SHEETS = ("assets/ui/reactions/", "assets/ui/boost/")


def target(rel, w, h):
    """The size to save `rel` at, or None to leave it."""
    name = os.path.basename(rel)
    if rel.startswith("assets/story/") and (name.startswith("pc_") or name.startswith("bvg_")):
        box = (1920, 1080)
    elif rel.startswith(STILLS):
        box = (1280, 720)
    elif rel.startswith("assets/ui/tracks/bg/"):
        box = (1600, 100000)
    elif rel.startswith("assets/ui/") and not rel.startswith(SHEETS):
        box = (1280, 100000)
    else:
        return None
    k = min(box[0] / w, box[1] / h)
    if k >= 1.0:
        return None
    return max(1, round(w * k)), max(1, round(h * k))


def main():
    root = sys.argv[1]
    n = 0
    before = after = 0
    for d, _, files in os.walk(os.path.join(root, "assets")):
        for f in files:
            if not f.lower().endswith(EXT):
                continue
            p = os.path.join(d, f)
            rel = os.path.relpath(p, root).replace(os.sep, "/")
            try:
                im = Image.open(p)
                w, h = im.size
            except Exception:
                continue
            size = target(rel, w, h)
            if size is None:
                continue
            b = os.path.getsize(p)
            im = im.resize(size, Image.LANCZOS)
            ext = f.lower().rsplit(".", 1)[1]
            if ext in ("jpg", "jpeg"):
                im.convert("RGB").save(p, "JPEG", quality=92)
            elif ext == "webp":
                im.save(p, "WEBP", quality=92)
            else:
                im.save(p, "PNG", optimize=True)
            n += 1
            before += b
            after += os.path.getsize(p)
    print("android_pictures: %d pictures made smaller, %.0f MB -> %.0f MB (source files)" % (n, before / 1e6, after / 1e6))


if __name__ == "__main__":
    main()
