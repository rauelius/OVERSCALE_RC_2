"""The Top of Doom item icon (assets/ui/items/top.png): a red and black
spinning top with a gold rim, mean eyes and speed swirls. A stand-in until
there's painted art, in the same style as tools/make_gum_icon.py.
    python3 tools/make_top_icon.py
"""
import math
from PIL import Image, ImageDraw, ImageFilter

S = 1024
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
OUT = "assets/ui/items/top.png"
OL = (34, 14, 26, 255)


def poly_with_outline(pts, fill, width=26):
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    o = m.filter(ImageFilter.MaxFilter(width | 1))
    img.alpha_composite(Image.composite(Image.new("RGBA", (S, S), OL), Image.new("RGBA", (S, S), (0, 0, 0, 0)), o))
    img.alpha_composite(Image.composite(Image.new("RGBA", (S, S), fill), Image.new("RGBA", (S, S), (0, 0, 0, 0)), m))
    return m


def ellipse_pts(cx, cy, rx, ry, a0=0, a1=2 * math.pi, n=80):
    return [(cx + rx * math.cos(a0 + (a1 - a0) * i / n), cy + ry * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


cx, cy = 512, 470
# Speed swirls behind it.
d = ImageDraw.Draw(img)
for k, (r, a) in enumerate([(400, 0.0), (430, 2.1), (380, 4.0)]):
    pts = ellipse_pts(cx, cy + 40, r, r * 0.33, a, a + 1.6, 40)
    d.line(pts, fill=(255, 210, 120, 150), width=22 - k * 4)
# The cone down to its point.
cone = [(cx - 300, cy)] + [(cx + 300 * math.cos(math.pi * i / 30), cy + 40 * math.sin(math.pi * i / 30)) for i in range(31)][::-1][:1] + [(cx + 300, cy), (cx + 20, cy + 380), (cx - 20, cy + 380)]
poly_with_outline([(cx - 300, cy), (cx + 300, cy), (cx + 22, cy + 390), (cx - 22, cy + 390)], (200, 25, 35, 255))
# Black stripes on the cone.
for k in (-1, 1):
    d.polygon([(cx + k * 120, cy + 10), (cx + k * 190, cy + 10), (cx + k * 12, cy + 370), (cx + k * 4, cy + 370)], fill=(20, 16, 20, 255))
# The gold rim.
poly_with_outline(ellipse_pts(cx, cy, 330, 70), (240, 180, 60, 255))
d.ellipse((cx - 300, cy - 70, cx + 300, cy + 30), fill=(255, 215, 110, 255))
# The black dome on top, and the knob.
poly_with_outline(ellipse_pts(cx, cy - 20, 280, 170, math.pi, 2 * math.pi) + [(cx + 280, cy - 20)], (28, 22, 28, 255))
poly_with_outline([(cx - 34, cy - 260), (cx + 34, cy - 260), (cx + 44, cy - 160), (cx - 44, cy - 160)], (240, 180, 60, 255), 20)
# Mean eyes.
for k in (-1, 1):
    ex = cx + k * 110
    d.polygon([(ex - 60, cy - 120), (ex + 60, cy - 120 + k * 0), (ex + 40 * k, cy - 70), (ex - 40 * k, cy - 70)], fill=(255, 60, 40, 255))
    d.ellipse((ex - 22, cy - 112, ex + 22, cy - 76), fill=(255, 235, 200, 255))
    d.line([(ex - 70 * k, cy - 150), (ex + 60 * k, cy - 122)], fill=(255, 80, 50, 255), width=18)
# Gloss.
g = Image.new("L", (S, S), 0)
ImageDraw.Draw(g).ellipse((cx - 220, cy - 175, cx - 60, cy - 120), fill=150)
g = g.filter(ImageFilter.GaussianBlur(18))
img.alpha_composite(Image.composite(Image.new("RGBA", (S, S), (255, 255, 255, 255)), Image.new("RGBA", (S, S), (0, 0, 0, 0)), g))
img.resize((256, 256), Image.LANCZOS).save(OUT)
print("wrote", OUT)
