"""Replace the surname on two driver name plates with an initial (Oct 12:
"Olivia S." and "Wilson F.", so no car/tyre brand names). Paints over the
surname with the plate's own background, then draws the initial in the
plates' orange gradient style with the game's Barlow Condensed Black Italic.

usage: python3 -I tools/ui/fix_driver_plates.py <original plates dir> <out dir>
The originals are kept in the repo's history (assets/ui/drivers before Oct 12).
"""
import sys

from PIL import Image, ImageDraw, ImageFont

SRC, OUT = sys.argv[1], sys.argv[2]
FONT = "assets/fonts/BarlowCondensed-BlackItalic.ttf"
# plate: (surname box x0, y0, x1, y1), initial text, font size
PLATES = {
    "olivia": ((89, 75, 322, 123), "S.", 50),
    "wilson": ((113, 83, 337, 131), "F.", 54),
}

for name, ((x0, y0, x1, y1), text, size) in PLATES.items():
    im = Image.open(f"{SRC}/{name}_plate.png").convert("RGBA")
    px = im.load()
    # Fill the surname box row by row, blending the plate colours just
    # left and right of it.
    for y in range(y0, y1 + 1):
        def avg(xs):
            ps = [px[x, y] for x in xs]
            return [sum(p[i] for p in ps) / len(ps) for i in range(4)]
        l = avg(range(x0 - 4, x0))
        r = avg(range(x1 + 1, x1 + 5))
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, x1 - x0)
            px[x, y] = tuple(int(l[i] * (1 - t) + r[i] * t) for i in range(4))
    # The initial: orange gradient with a dark outline, like the surnames.
    font = ImageFont.truetype(FONT, size)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).text((x0 + 9, y0 - size * 0.18), text, font=font, fill=255)
    outline = Image.new("L", im.size, 0)
    ImageDraw.Draw(outline).text((x0 + 9, y0 - size * 0.18), text, font=font, fill=255, stroke_width=3, stroke_fill=255)
    dark = Image.new("RGBA", im.size, (25, 10, 0, 255))
    im.paste(dark, (0, 0), outline)
    grad = Image.new("RGBA", im.size)
    gp = grad.load()
    for y in range(im.height):
        t = min(1.0, max(0.0, (y - y0) / max(1, y1 - y0)))
        c = (255, int(200 - 110 * t), int(70 - 50 * t), 255)
        for x in range(im.width):
            gp[x, y] = c
    im.paste(grad, (0, 0), mask)
    im.save(f"{OUT}/{name}_plate.png")
    print("wrote", f"{OUT}/{name}_plate.png")
