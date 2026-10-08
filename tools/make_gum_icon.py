"""The Gum Drops item icon (assets/ui/items/gum.png): three sugared gum
drops, red, green and yellow, in the style of the other item icons (glossy,
dark outline). A stand-in until there's painted art.
    python3 tools/make_gum_icon.py
"""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 1024          # drawn big, scaled to 256
OUT = "assets/ui/items/gum.png"


def drop_mask(cx, by, rx, h):
    """A gum drop's silhouette: a squat dome on a slightly rounded base."""
    pts = []
    for i in range(61):
        t = math.pi * i / 60
        k = math.sin(t)
        x = cx + rx * math.cos(t) * (1.0 - 0.22 * k ** 2)
        y = by - h * k ** 0.75
        pts.append((x, y))
    for i in range(1, 30):
        t = math.pi * i / 30
        pts.append((cx - rx * math.cos(t), by + rx * 0.16 * math.sin(t)))
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def shade(mask, color, cx, by, rx, h):
    a = np.asarray(mask, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    # light from the top left
    lx, ly = cx - rx * 0.35, by - h * 0.75
    d = np.sqrt(((xx - lx) / (rx * 1.6)) ** 2 + ((yy - ly) / (h * 1.5)) ** 2)
    k = np.clip(1.15 - d, 0.0, 1.0)
    base = np.array(color, dtype=np.float32)
    dark = base * 0.45
    light = np.minimum(base * 1.25 + 40, 255)
    rgb = dark[None, None, :] * (1 - k[..., None]) + light[None, None, :] * k[..., None]
    rgba = np.dstack([rgb, a * 255]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def gum(img, cx, by, rx, h, color, seed):
    m = drop_mask(cx, by, rx, h)
    outline = m.filter(ImageFilter.MaxFilter(29))
    ol = Image.new("RGBA", (S, S), (34, 14, 26, 255))
    img.alpha_composite(Image.composite(ol, Image.new("RGBA", (S, S), (0, 0, 0, 0)), outline))
    img.alpha_composite(shade(m, color, cx, by, rx, h))
    # gloss: a soft white streak on the upper left
    g = Image.new("L", (S, S), 0)
    ImageDraw.Draw(g).ellipse((cx - rx * 0.62, by - h * 0.92, cx - rx * 0.12, by - h * 0.55), fill=170)
    g = g.filter(ImageFilter.GaussianBlur(14))
    g = Image.fromarray((np.asarray(g, dtype=np.float32) * (np.asarray(m, dtype=np.float32) / 255.0)).astype(np.uint8))
    img.alpha_composite(Image.composite(Image.new("RGBA", (S, S), (255, 255, 255, 255)), Image.new("RGBA", (S, S), (0, 0, 0, 0)), g))
    # sugar crystals
    r = random.Random(seed)
    d = ImageDraw.Draw(img)
    ma = np.asarray(m)
    for _ in range(70):
        x = r.uniform(cx - rx, cx + rx)
        y = r.uniform(by - h, by)
        if ma[int(min(y, S - 1)), int(min(x, S - 1))] < 200:
            continue
        s = r.uniform(4, 9)
        ang = r.uniform(0, math.pi)
        pts = [(x + s * math.cos(ang + q * math.pi / 2), y + s * math.sin(ang + q * math.pi / 2)) for q in range(4)]
        d.polygon(pts, fill=(255, 255, 255, r.randint(150, 245)))


img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
gum(img, 330, 540, 215, 300, (40, 200, 70), 2)     # green, back left
gum(img, 700, 500, 205, 290, (255, 200, 30), 3)    # yellow, back right
gum(img, 512, 800, 250, 345, (235, 30, 55), 1)     # red, in front
img.resize((256, 256), Image.LANCZOS).save(OUT)
print("wrote", OUT)
