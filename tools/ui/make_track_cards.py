#!/usr/bin/env python3
"""(Nov 23, Rauel Q5-Q12) Track paintings in, game pictures out.

  python3 -I tools/ui/make_track_cards.py <painting> <track id>

The painting (GPT's 1536x1024, or any size) is cropped to 16:9 around its
centre and saved as assets/ui/tracks/big/<id>.jpg (1920x1080, the full-screen
background) and assets/ui/tracks/<id>.png (640x360, the card picture), so
both come from the same painting. Run the editor import afterwards.
"""
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main(src: str, tid: str) -> None:
    im = Image.open(src).convert("RGB")
    w, h = im.size
    if w / h > 16 / 9:
        nw = round(h * 16 / 9)
        im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = round(w * 9 / 16)
        im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    big = im.resize((1920, 1080), Image.LANCZOS)
    big.save(os.path.join(ROOT, "assets/ui/tracks/big/%s.jpg" % tid), quality=88, optimize=True)
    im.resize((640, 360), Image.LANCZOS).save(os.path.join(ROOT, "assets/ui/tracks/%s.png" % tid), optimize=True)
    print("ok", tid)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
