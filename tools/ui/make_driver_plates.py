"""Name plates for Rauel's new drivers (Oct 29, 2026), on Chase's plate
design (the checker and chevrons, assets/ui/drivers/chase_plate.png): his
name is painted out with the panel's own dark, then each driver's name goes
in the plates' style, the first line white, the second in the orange
gradient, Barlow Condensed Black Italic with a dark outline. A one-line name
is white and bigger (like Snakes').

usage: python3 -I tools/ui/make_driver_plates.py [ids...]   (from the repo root;
no ids: all of them)
"""
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = "assets/fonts/BarlowCondensed-BlackItalic.ttf"
BASE = "assets/ui/drivers/chase_plate.png"
# The name area on Chase's plate, and the width a line may use.
X0, Y0, X1, Y1 = 97, 36, 283, 124
MAX_W = 178
NAMES = {
    "thenny": ["T-HENNY"],
    "eliza": ["ELIZA", "VIENTO"],
    "shen": ["SHEN", "VIENTO"],
    "lucius_jozi": ["LUCIUS & JOZI", "VIENTO"],
    "saint_germain": ["ST. GERMAIN"],
    "vice_dean": ["VICE DEAN", "STARMER"],
    "winona": ["WINONA", "WHITE"],
    "mr_e": ["MR. E"],
    "grey": ["GREY", "ELWIN"],
}


def blank():
    im = Image.open(BASE).convert("RGBA")
    px = im.load()
    for y in range(Y0, Y1 + 1):
        # The panel's dark just left of the name, carried across the row.
        ps = [px[x, y] for x in range(X0 - 5, X0 - 1)]
        c = tuple(int(sum(p[i] for p in ps) / len(ps)) for i in range(4))
        for x in range(X0, X1 + 1):
            px[x, y] = c
    return im


def draw_line(im, text, x, y, size, top, bottom):
    font = ImageFont.truetype(FONT, size)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).text((x, y), text, font=font, fill=255)
    outline = Image.new("L", im.size, 0)
    ImageDraw.Draw(outline).text((x, y), text, font=font, fill=255, stroke_width=3, stroke_fill=255)
    dark = Image.new("RGBA", im.size, (12, 8, 6, 255))
    im.paste(dark, (0, 0), outline)
    box = mask.getbbox()
    grad = Image.new("RGBA", im.size)
    gp = grad.load()
    for yy in range(box[1], box[3]):
        t = (yy - box[1]) / max(1, box[3] - box[1] - 1)
        col = tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3)) + (255,)
        for xx in range(box[0], box[2]):
            gp[xx, yy] = col
    im.paste(grad, (0, 0), mask)


def fit(text, size):
    font = ImageFont.truetype(FONT, size)
    while font.getbbox(text)[2] > MAX_W and size > 12:
        size -= 1
        font = ImageFont.truetype(FONT, size)
    return size


WHITE = ((255, 255, 255), (200, 200, 205))
ORANGE = ((255, 196, 60), (240, 110, 10))

for did, lines in NAMES.items():
    if sys.argv[1:] and did not in sys.argv[1:]:
        continue
    im = blank()
    if len(lines) == 1:
        s = fit(lines[0], 60)
        draw_line(im, lines[0], X0 + 4, 52 - (s - 54) * 0.5, s, *WHITE)
    else:
        s1 = fit(lines[0], 44)
        s2 = fit(lines[1], 56)
        draw_line(im, lines[0], X0 + 6, 36 + (44 - s1) * 0.6, s1, *WHITE)
        draw_line(im, lines[1], X0 + 2, 74, s2, *ORANGE)
    im.save("assets/ui/drivers/%s_plate.png" % did, optimize=True)
    print("plate", did)
