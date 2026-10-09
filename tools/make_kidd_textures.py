# Run: python3 tools/make_kidd_textures.py assets/textures
# Captain Kidd textures: tattered black sails (with and without the skull
# and crossbones) and the Jolly Roger flag. RGBA, alpha = cloth.
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]
def jolly(d, cx, cy, s, col=(232, 226, 210, 255)):
    # crossbones
    for a in (math.radians(35), math.radians(-35)):
        dx, dy = math.cos(a) * s * 1.05, math.sin(a) * s * 1.05
        d.line([(cx - dx, cy + s * 0.55 - dy), (cx + dx, cy + s * 0.55 + dy)], fill=col, width=int(s * 0.2))
        for sx in (-1, 1):
            ex, ey = cx + sx * dx, cy + s * 0.55 + sx * dy
            px, py = -math.sin(a) * s * 0.1, math.cos(a) * s * 0.1
            for k in (-1, 1):
                r = s * 0.13
                d.ellipse([ex + k * px - r, ey + k * py - r, ex + k * px + r, ey + k * py + r], fill=col)
    # skull
    d.ellipse([cx - s * 0.62, cy - s * 0.75, cx + s * 0.62, cy + s * 0.38], fill=col)
    d.rounded_rectangle([cx - s * 0.36, cy + s * 0.05, cx + s * 0.36, cy + s * 0.62], radius=int(s * 0.12), fill=col)
    dark = (18, 17, 18, 255)
    for sx in (-1, 1):
        ex = cx + sx * s * 0.26
        d.ellipse([ex - s * 0.19, cy - s * 0.3, ex + s * 0.19, cy + s * 0.04], fill=dark)
    d.polygon([(cx, cy + s * 0.08), (cx - s * 0.09, cy + s * 0.26), (cx + s * 0.09, cy + s * 0.26)], fill=dark)
    for k in range(-2, 3):
        x = cx + k * s * 0.12
        d.line([(x, cy + s * 0.38), (x, cy + s * 0.6)], fill=dark, width=max(2, int(s * 0.035)))
    d.line([(cx - s * 0.32, cy + s * 0.44), (cx + s * 0.32, cy + s * 0.44)], fill=dark, width=max(2, int(s * 0.03)))

def cloth(w, h, seed, skull, ragged_bottom=True, ragged_end=False):
    random.seed(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # the cloth outline: straight top, frayed sides, torn bottom
    pts = [(0, 0), (w, 0)]
    y = 0
    while y < h * 0.86:
        y += random.randint(h // 30, h // 12)
        pts.append((w - random.randint(0, w // 28 if not ragged_end else w // 6), min(y, h)))
    x = w
    while x > 0:
        x -= random.randint(w // 26, w // 9)
        depth = random.randint(int(h * 0.0), int(h * 0.2)) if ragged_bottom else random.randint(0, h // 30)
        pts.append((max(x, 0), h - depth))
    y = h
    side = []
    while y > h * 0.1:
        y -= random.randint(h // 30, h // 12)
        side.append((random.randint(0, w // 28), max(y, 0)))
    pts += side
    shape = Image.new("L", (w, h), 0)
    ImageDraw.Draw(shape).polygon(pts, fill=255)
    img = Image.new("RGBA", (w, h), (34, 31, 32, 255))
    d = ImageDraw.Draw(img)
    # weathering: patches and vertical seams
    for i in range(int(w * h / 9000)):
        x, y = random.randint(0, w), random.randint(0, h)
        r = random.randint(8, 46)
        c = random.randint(22, 58)
        d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=(c, c - 3, c - 2, 255))
    img = img.filter(ImageFilter.GaussianBlur(5))
    d = ImageDraw.Draw(img)
    for k in range(1, 6):
        x = w * k / 6 + random.randint(-6, 6)
        d.line([(x, 0), (x, h)], fill=(20, 19, 20, 255), width=3)
    img.putalpha(shape)
    d = ImageDraw.Draw(img)
    if skull:
        jolly(d, w * 0.5, h * 0.42, min(w, h) * 0.24)
    # holes (after the skull: it's torn too)
    for i in range(random.randint(4, 7)):
        x, y = random.randint(int(w * 0.1), int(w * 0.9)), random.randint(int(h * 0.12), int(h * 0.82))
        r = random.randint(min(w, h) // 40, min(w, h) // 14)
        poly = [(x + math.cos(a) * r * random.uniform(0.5, 1.3), y + math.sin(a) * r * random.uniform(0.5, 1.3)) for a in [i2 * math.tau / 9 for i2 in range(9)]]
        d.polygon(poly, fill=(0, 0, 0, 0))
    return img

cloth(1024, 768, 3, True).save(f"{OUT}/kidd_sail_skull.png")
cloth(1024, 640, 8, False).save(f"{OUT}/kidd_sail.png")
f = cloth(512, 320, 5, False, ragged_bottom=False, ragged_end=True)
d = ImageDraw.Draw(f)
jolly(d, 230, 160, 90)
f.save(f"{OUT}/kidd_flag.png")
