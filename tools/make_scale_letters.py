"""Basher Park's S, A and L collectible letters (Oct 24, 2026; Rauel: the
letters are now S-C-A-L-E instead of P-O-C-K-E-T).

    python3 tools/make_scale_letters.py <Fredoka-700 font file> assets/textures/basher

C and E keep their painted kit-sheet letters (bp_letter_C/E.png); S, A and L
are drawn here to sit with them: a chunky glossy coloured rim, a thin dark
line, a glowing yellow face, silver bolts and a darker side for depth.
Font: Fredoka (SIL Open Font License), only rasterized into the PNGs.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

FONT, OUT = sys.argv[1], sys.argv[2]
SS = 3                      # supersampling
W, H = 320, 330             # canvas; cropped after (the old letters are about 240 x 270)
COLORS = {"S": (0.86, 0.14, 0.12), "A": (0.12, 0.42, 0.85), "L": (0.98, 0.45, 0.08)}
LIGHT = np.array([-0.45, -0.6, 0.66])
LIGHT /= np.linalg.norm(LIGHT)


def disk(r):
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def shade(mask, blur, depth):
    """Lambert light on a puffy height field made from the mask."""
    h = ndi.gaussian_filter(ndi.distance_transform_edt(mask).clip(0, blur * 2.0), blur) * depth
    gy, gx = np.gradient(h)
    n = np.dstack([-gx, -gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    lam = (n @ LIGHT).clip(0, 1)
    spec = lam ** 40
    return lam, spec


def letter(ch, rgb):
    w, h = W * SS, H * SS
    font = ImageFont.truetype(FONT, int(285 * SS))
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    bb = d.textbbox((0, 0), ch, font=font)
    gw, gh = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((w - gw) / 2 - bb[0] - 6 * SS, (h - gh) / 2 - bb[1] - 8 * SS), ch, font=font, fill=255)
    face = np.array(img) > 127
    rim = ndi.binary_dilation(face, disk(21 * SS))
    line = ndi.binary_dilation(face, disk(4 * SS))
    side = ndi.shift(rim.astype(float), (9 * SS, 7 * SS), order=0) > 0.5
    base = np.array(rgb)
    out = np.zeros((h, w, 4))
    # The side (depth): the rim colour, dark.
    sd = side & ~rim
    out[sd, :3] = base * 0.42
    out[sd, 3] = 1
    # The rim: glossy, lit from top left.
    lam, spec = shade(rim, 9 * SS, 1.6)
    col = base[None, None, :] * (0.45 + 0.75 * lam[..., None]) + spec[..., None] * 0.9
    out[rim, :3] = col[rim]
    out[rim, 3] = 1
    # The thin dark line round the face.
    ln = line & ~face
    out[ln, :3] = base * 0.35
    # The face: yellow, glowing from its middle, a little puffy.
    dist = ndi.distance_transform_edt(face)
    glow = (dist / max(dist.max(), 1)).clip(0, 1)
    flam, fspec = shade(face, 6 * SS, 1.0)
    yel = np.array([1.0, 0.8, 0.05])[None, None, :] * (0.85 + 0.15 * glow[..., None]) \
        + np.array([0.0, 0.2, 0.45])[None, None, :] * glow[..., None] ** 1.5
    yel = yel * (0.88 + 0.22 * flam[..., None]) + fspec[..., None] * 0.5
    out[face, :3] = yel[face]
    out[..., :3] = out[..., :3].clip(0, 1)
    # Bolts: in each corner of the face, where it's widest.
    r = 9 * SS
    ys, xs = np.mgrid[0:h, 0:w]
    cy, cx = np.nonzero(face)
    my, mx = cy.mean(), cx.mean()
    placed = []
    for qy in (-1, 1):
        for qx in (-1, 1):
            q = face & ((ys - my) * qy > 0) & ((xs - mx) * qx > 0)
            if not q.any():
                continue
            # The face point farthest into this corner that still fits a bolt.
            ok = q & (dist > r + 4 * SS)
            if not ok.any():
                continue
            score = np.where(ok, (ys - my) * qy + (xs - mx) * qx, -1e9)
            by, bx = np.unravel_index(np.argmax(score), score.shape)
            if any((by - py) ** 2 + (bx - px) ** 2 < (3.5 * r) ** 2 for py, px in placed):
                continue
            placed.append((by, bx))
            bolt = (ys - by) ** 2 + (xs - bx) ** 2 <= r * r
            bl, bs = shade(bolt, 2 * SS, 3.0)
            grey = 0.35 + 0.55 * bl + bs * 0.8
            ring = bolt & ((ys - by) ** 2 + (xs - bx) ** 2 >= (r - 1.5 * SS) ** 2)
            out[bolt, :3] = grey[bolt, None]
            out[ring, :3] = 0.2
    im = Image.fromarray((out * 255).astype(np.uint8), "RGBA")
    im = im.resize((W, H), Image.LANCZOS)
    return im.crop(im.getbbox())


for ch, rgb in COLORS.items():
    im = letter(ch, rgb)
    im.save(f"{OUT}/bp_letter_{ch}.png")
    print(ch, im.size)
