"""Basher Park textures cut from Rauel's kit sheets and concept props
(Oct 11). Run with python3 -I tools/make_basher_textures.py <art dir> (the folder holding
"Assets/", "Meriden Markham Airport/", ...). Writes PNGs to
assets/textures/basher/.

Surfaces are cut from the swatches, their baked lighting flattened (divided
by a heavy blur), resized and made seamless (blended with a half-offset copy
of themselves toward the edges). Signs and sprites keep the sheets' alpha;
the kit 3 collectibles are cut off their grey backdrop."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ART = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures", "basher")
ONLY = sys.argv[2:] if len(sys.argv) > 2 else None


def load(rel, mode="RGB"):
    return Image.open(os.path.join(ART, rel)).convert(mode)


def arr(im):
    return np.asarray(im, dtype=np.float32) / 255.0


def img(a, mode=None):
    a = np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(a, mode)


def flatten(a, sigma=40.0, keep=0.25):
    """Take out the swatch's own light (big soft gradients), keep a bit."""
    lum = a[..., :3].mean(axis=2)
    blur = ndimage.gaussian_filter(lum, sigma)
    gain = lum.mean() / np.maximum(blur, 1e-3)
    gain = gain ** (1.0 - keep)
    out = a.copy()
    out[..., :3] = a[..., :3] * gain[..., None]
    return out


def seamless(a, frac=0.3):
    """Blend toward a half-offset copy near the edges: tiles without seams."""
    h, w = a.shape[:2]
    rolled = np.roll(np.roll(a, h // 2, axis=0), w // 2, axis=1)
    def ramp(n):
        t = np.minimum(np.arange(n), np.arange(n)[::-1]) / (n * frac)
        t = np.clip(t, 0, 1)
        return t * t * (3 - 2 * t)
    wy = ramp(h)[:, None]
    wx = ramp(w)[None, :]
    m = (wy * wx)[..., None]
    return a * m + rolled * (1 - m)


def surface(name, rel, box, size=512, sigma=40.0, keep=0.25, frac=0.3, sat=1.0, gain=1.0, size_h=None):
    if ONLY and name not in ONLY:
        return
    im = load(rel).crop(box).resize((size, size_h or size), Image.LANCZOS)
    a = flatten(arr(im), sigma * size / 512.0, keep)
    if sat != 1.0:
        g = a.mean(axis=2, keepdims=True)
        a = g + (a - g) * sat
    a = seamless(a * gain, frac)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def strip_tile(name, rel, box, size=512, sigma=30.0, axis=1, sat=1.0, gain=1.0, hue=None):
    """A strip (corrugation, planks) repeated along `axis` with random
    flips, then made seamless: container sides, plywood."""
    if ONLY and name not in ONLY:
        return
    im = load(rel).crop(box)
    a = flatten(arr(im), sigma, 0.3)
    h, w = a.shape[:2]
    if axis == 1:   # repeat across (x): scale to full height first
        s = size / h
        a = arr(img(a).resize((max(8, int(w * s)), size), Image.LANCZOS))
        reps = int(np.ceil(size / a.shape[1])) + 1
        a = np.concatenate([a] * reps, axis=1)[:, :size]
    else:
        s = size / w
        a = arr(img(a).resize((size, max(8, int(h * s))), Image.LANCZOS))
        reps = int(np.ceil(size / a.shape[0])) + 1
        rng = np.random.default_rng(3)
        parts = []
        for k in range(reps):
            p = np.roll(a, int(rng.integers(0, size)), axis=1)
            if k % 2:
                p = p[:, ::-1]
            parts.append(p)
        a = np.concatenate(parts, axis=0)[:size]
    if sat != 1.0:
        g = a.mean(axis=2, keepdims=True)
        a = g + (a - g) * sat
    if hue is not None:
        a = shift_hue(a, hue)
    a = seamless(a * gain, 0.18)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def shift_hue(a, deg):
    im = img(a).convert("HSV")
    h = np.asarray(im).astype(np.int16)
    h[..., 0] = (h[..., 0] + int(deg / 360.0 * 255)) % 255
    return arr(Image.fromarray(h.astype(np.uint8), "HSV").convert("RGB"))


def quad_strip(name, rel, quad, strip=(512, 64), size=512, sigma=20.0, sat=1.0, gain=1.0):
    """A face seen in perspective (quad: UL, LL, LR, UR in the sheet) mapped
    to a flat strip, stacked into a square with shuffled offsets (rows of
    panels, a ledge's painted top) and made seamless."""
    if ONLY and name not in ONLY:
        return
    im = load(rel)
    flat = [c for pt in quad for c in pt]
    st = im.transform(strip, Image.QUAD, flat, Image.BICUBIC)
    a = flatten(arr(st), sigma, 0.3)
    rng = np.random.default_rng(len(name))
    rows = []
    while sum(r.shape[0] for r in rows) < size:
        r = np.roll(a, int(rng.integers(0, strip[0])), axis=1)
        if len(rows) % 2:
            r = r[:, ::-1]
        rows.append(r)
    a = np.concatenate(rows, axis=0)[:size]
    a = arr(img(a).resize((size, size), Image.LANCZOS))
    if sat != 1.0:
        g = a.mean(axis=2, keepdims=True)
        a = g + (a - g) * sat
    a = seamless(a * gain, 0.2)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def sprite(name, rel, box, max_size=512, pad=4):
    """A cut-out from an alpha sheet, trimmed to its alpha."""
    if ONLY and name not in ONLY:
        return
    im = load(rel, "RGBA").crop(box)
    a = np.asarray(im)[..., 3]
    # (only the biggest piece: no corners of the neighbours)
    lab, n = ndimage.label(a > 30)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(lab), lab, index=np.arange(1, n + 1))
        keep = lab == (1 + int(np.argmax(sizes)))
        keep = ndimage.binary_dilation(keep, iterations=2)
        px = np.array(im)
        px[..., 3] = np.where(keep, px[..., 3], 0)
        im = Image.fromarray(px, "RGBA")
        a = px[..., 3]
    ys, xs = np.nonzero(a > 30)
    im = im.crop((max(xs.min() - pad, 0), max(ys.min() - pad, 0), min(xs.max() + pad, im.width), min(ys.max() + pad, im.height)))
    im.thumbnail((max_size, max_size), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))
    print("wrote", name, im.size)


def cutout(name, rel, box, max_size=512, tol=0.13, hole_min=200):
    """A cut-out from a sheet with a plain grey backdrop (kit 3): the grey
    (unsaturated, near the backdrop's value) that touches the border, and
    big grey holes inside (the O's middle), become transparent."""
    if ONLY and name not in ONLY:
        return
    im = load(rel).crop(box)
    a = arr(im)
    mx = a.max(axis=2)
    mn = a.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg_v = np.median(border.max(axis=1))
    greyish = (sat < 0.12) & (np.abs(mx - bg_v) < tol + 0.12)
    # (soft drop shadows under the objects are darker grey: still backdrop)
    greyish |= (sat < 0.10) & (mx < bg_v + 0.05) & (mx > bg_v * 0.45)
    lab, n = ndimage.label(greyish)
    edge_labels = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge_labels))
    sizes = ndimage.sum(np.ones_like(lab), lab, index=np.arange(n + 1))
    big = sizes > hole_min
    bg |= big[lab] & greyish & (lab > 0)
    bg = ndimage.binary_opening(bg, iterations=1)
    fg = ~bg
    fg = ndimage.binary_fill_holes(fg) & ~(big[lab] & greyish & (lab > 0))
    alpha = ndimage.gaussian_filter(fg.astype(np.float32), 0.8)
    rgba = np.dstack([a, alpha])
    out = img(rgba, "RGBA")
    ys, xs = np.nonzero(alpha > 0.1)
    out = out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    out.thumbnail((max_size, max_size), Image.LANCZOS)
    out.save(os.path.join(OUT, name + ".png"))
    print("wrote", name, out.size)


def hazard(name, size=256, w=1.0 / 6.0):
    """Yellow and black diagonal stripes, worn (ramp tops, kickers)."""
    if ONLY and name not in ONLY:
        return
    yy, xx = np.mgrid[0:size, 0:size] / size
    band = ((xx + yy) / (2 * w * 0.5 / 0.5)) % 1.0
    stripe = (((xx + yy) * (1.0 / w)) % 2.0) < 1.0
    yel = np.array([0.98, 0.76, 0.1])
    blk = np.array([0.08, 0.08, 0.09])
    a = np.where(stripe[..., None], yel, blk).astype(np.float32)
    rng = np.random.default_rng(5)
    n = ndimage.gaussian_filter(rng.random((size, size)), 2.0)
    n = (n - n.mean()) / n.std()
    wear = ndimage.gaussian_filter(rng.random((size, size)), 6.0)
    wear = (wear - wear.mean()) / wear.std()
    a *= (1.0 + 0.06 * n)[..., None]
    scuff = (wear > 1.6)[..., None]
    a = np.where(scuff, a * 0.55 + 0.25, a)
    a = seamless(a, 0.01)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def brushed(name, size=512):
    """Scratched steel (rails, coping): brushed streaks, scratches, a
    little warmth (the kit's steel is lit warm)."""
    if ONLY and name not in ONLY:
        return
    rng = np.random.default_rng(11)
    base = rng.random((size, size)).astype(np.float32)
    streak = ndimage.gaussian_filter(base, (0.6, 18.0), mode="wrap")
    streak = (streak - streak.mean()) / streak.std()
    blot = ndimage.gaussian_filter(rng.random((size, size)), 24.0, mode="wrap")
    blot = (blot - blot.mean()) / blot.std()
    v = 0.62 + 0.05 * streak + 0.025 * blot
    im = img(np.dstack([v, v, v]))
    d = ImageDraw.Draw(im)
    for i in range(260):
        x, y = rng.random(2) * size
        ang = rng.normal(0.0, 0.5)
        ln = rng.uniform(6, 50)
        c = int(rng.uniform(150, 235))
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d.line([(x + ox, y + oy), (x + ox + np.cos(ang) * ln, y + oy + np.sin(ang) * ln)], fill=(c, c, c), width=1)
    a = arr(im)
    a = a * np.array([1.03, 1.0, 0.95], dtype=np.float32)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def painted_steel(name, rel, box, size=512):
    """The ramps' blue-grey steel sides: the kit's paint colour and its chips
    (sampled from the sheet), worn paint, a rivet row along each panel's
    edges (a panel = the tile)."""
    if ONLY and name not in ONLY:
        return
    src = arr(load(rel).crop(box)).reshape(-1, 3)
    lum = src.mean(axis=1)
    paint = np.median(src[lum < np.percentile(lum, 60)], axis=0)
    chip = np.median(src[lum > np.percentile(lum, 93)], axis=0)
    rng = np.random.default_rng(21)
    n1 = ndimage.gaussian_filter(rng.random((size, size)), 1.2, mode="wrap")
    n2 = ndimage.gaussian_filter(rng.random((size, size)), 11.0, mode="wrap")
    n3 = ndimage.gaussian_filter(rng.random((size, size)), 2.5, mode="wrap")
    z = lambda n: (n - n.mean()) / n.std()
    a = paint[None, None, :] * (1.0 + 0.05 * z(n1) + 0.07 * z(n2))[..., None]
    chips = (z(n2) * 0.8 + z(n3) * 0.5) > 1.75
    a = np.where(chips[..., None], chip[None, None, :] * (0.9 + 0.1 * z(n1))[..., None], a)
    im = img(a)
    d = ImageDraw.Draw(im)
    for y in (22, size - 22):
        for x in range(32, size, 64):
            d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(150, 156, 162))
            d.ellipse([x - 3, y - 4, x + 2, y + 1], fill=(205, 210, 214))
    d.line([(0, 2), (size, 2)], fill=(30, 36, 44), width=3)
    a = arr(im)
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name, paint, chip)


def face(name, rel, quad, size):
    """A face of a prop (straightened, not tiled): a locker bank's front, a
    trophy case, a vending machine."""
    if ONLY and name not in ONLY:
        return
    im = load(rel)
    st = im.transform(size, Image.QUAD, [c for pt in quad for c in pt], Image.BICUBIC)
    st.save(os.path.join(OUT, name + ".png"))
    print("wrote", name, st.size)


def logo(name, rel, box, size=256):
    """The gold Spartan helmet off a locker door: gold (high red, high green,
    low blue) becomes the logo, the red paint and steel transparent."""
    if ONLY and name not in ONLY:
        return
    a = arr(load(rel).crop(box))
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    gold = np.clip((g - 0.42) / 0.12, 0, 1) * np.clip((r - 0.65) / 0.1, 0, 1) * np.clip((0.62 - b) / 0.12, 0, 1)
    gold = ndimage.binary_opening(gold > 0.5, iterations=1).astype(np.float32) * gold
    lab, n = ndimage.label(gold > 0.3)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(lab), lab, index=np.arange(1, n + 1))
        big = 1 + np.argsort(sizes)[::-1][:3]
        gold = gold * np.isin(lab, big)
    col = np.dstack([np.full_like(r, 0.98), np.full_like(r, 0.76), np.full_like(r, 0.22)])
    col = col * (0.85 + 0.3 * (g[..., None] - 0.5))
    out = img(np.dstack([col, ndimage.gaussian_filter(gold, 0.6)]), "RGBA")
    al = np.asarray(out)[..., 3]
    ys, xs = np.nonzero(al > 20)
    out = out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    out.thumbnail((size, size), Image.LANCZOS)
    out.save(os.path.join(OUT, name + ".png"))
    print("wrote", name, out.size)


def helmet(name, size=256):
    """A Spartan helmet in profile (facing right), gold, after the school
    art's crest: dome, cheek guard and neck guard, the T-shaped face
    opening, a sweeping crest. Drawn (the art's logos are too small and
    split by locker doors to cut cleanly)."""
    if ONLY and name not in ONLY:
        return
    S = 4 * size
    k = S / 400.0
    P = lambda pts: [(x * k, y * k) for x, y in pts]
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    d.ellipse(P([(78, 92), (322, 330)]), fill=255)
    d.polygon(P([(230, 250), (322, 230), (318, 300), (300, 372), (246, 380)]), fill=255)   # cheek guard
    d.polygon(P([(80, 220), (150, 250), (150, 340), (96, 352), (70, 300)]), fill=255)      # neck guard
    # The face opening: the eye slot and the gap down between the cheeks.
    d.polygon(P([(214, 196), (340, 186), (340, 226), (264, 232), (282, 390), (238, 390), (228, 232), (214, 230)]), fill=0)
    # A brow ridge line and the crest (a thick arc over the dome).
    d.arc(P([(70, 84), (330, 338)]), 200, 330, fill=0, width=int(10 * k))
    pts_o, pts_i = [], []
    for t in np.linspace(0, 1, 40):
        a = np.deg2rad(-30 - 170 * t)
        r_o, r_i = 190 - 25 * t, 150 - 10 * t
        cx, cy = 205, 230
        pts_o.append((cx + np.cos(a) * r_o, cy + np.sin(a) * r_o * 0.95))
        pts_i.append((cx + np.cos(a) * r_i, cy + np.sin(a) * r_i * 0.95))
    d.polygon(P(pts_o + pts_i[::-1]), fill=255)
    for t in np.linspace(0.08, 0.92, 9):   # the crest's bristle lines
        a = np.deg2rad(-30 - 170 * t)
        cx, cy = 205, 230
        d.line(P([(cx + np.cos(a) * 156, cy + np.sin(a) * 148), (cx + np.cos(a) * 182, cy + np.sin(a) * 172)]), fill=0, width=int(5 * k))
    m = m.resize((size, size), Image.LANCZOS)
    al = np.asarray(m, dtype=np.float32) / 255.0
    yy = np.linspace(0, 1, size)[:, None] * np.ones((1, size))
    col = np.dstack([0.99 - 0.05 * yy, 0.80 - 0.14 * yy, 0.28 - 0.1 * yy])
    out = img(np.dstack([col, al]), "RGBA")
    out.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def banner(name, w=256, h=512):
    """A crimson Spartans pennant: gold border, the helmet, a pointed tail."""
    if ONLY and name not in ONLY:
        return
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    poly = [(0, 0), (w, 0), (w, h - 70), (w // 2, h), (0, h - 70)]
    d.polygon(poly, fill=(150, 18, 30, 255))
    inset = [(14, 14), (w - 14, 14), (w - 14, h - 80), (w // 2, h - 22), (14, h - 80)]
    d.line(inset + [inset[0]], fill=(240, 186, 60, 255), width=8)
    d.rectangle([0, 0, w, 26], fill=(110, 12, 22, 255))
    rng = np.random.default_rng(4)
    a = arr(im)
    n = ndimage.gaussian_filter(rng.random((h, w)), 3.0)
    a[..., :3] *= (0.92 + 0.16 * (n - n.min()) / (n.max() - n.min()))[..., None]
    fold = 0.9 + 0.1 * np.cos(np.linspace(0, 6 * np.pi, w))[None, :]
    a[..., :3] *= fold[..., None]
    im = img(a, "RGBA")
    lg = os.path.join(OUT, "bp_spartan_logo.png")
    if os.path.exists(lg):
        L = Image.open(lg).convert("RGBA")
        L.thumbnail((int(w * 0.72), int(h * 0.5)), Image.LANCZOS)
        im.alpha_composite(L, ((w - L.width) // 2, int(h * 0.2)))
    im.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def triangles(name, size=512):
    """The mall columns' wrap: big pink, purple and blue triangles."""
    if ONLY and name not in ONLY:
        return
    cols = [(236, 72, 140), (150, 70, 200), (70, 90, 210), (250, 120, 170), (110, 60, 180), (60, 140, 230)]
    im = Image.new("RGB", (size, size), cols[0])
    d = ImageDraw.Draw(im)
    n = 4
    c = size // n
    rng = np.random.default_rng(8)
    for i in range(n):
        for j in range(n):
            x, y = i * c, j * c
            k = int(rng.integers(0, len(cols)))
            if (i + j) % 2 == 0:
                d.polygon([(x, y), (x + c, y), (x, y + c)], fill=cols[k])
                d.polygon([(x + c, y), (x + c, y + c), (x, y + c)], fill=cols[(k + 2) % len(cols)])
            else:
                d.polygon([(x, y), (x + c, y + c), (x, y + c)], fill=cols[k])
                d.polygon([(x, y), (x + c, y), (x + c, y + c)], fill=cols[(k + 3) % len(cols)])
    a = arr(im)
    g = ndimage.gaussian_filter(np.random.default_rng(2).random((size, size)), 2.0)
    a *= (0.95 + 0.1 * (g - g.min()) / (g.max() - g.min()))[..., None]
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def recovery_pad(name, size=256):
    """The kit's green recovery pad seen from above: a grey steel ring with
    four green blocks and amber lights, the glowing green disc, a cross."""
    if ONLY and name not in ONLY:
        return
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = size / 2
    d.ellipse([2, 2, size - 2, size - 2], fill=(150, 154, 160, 255))
    d.ellipse([18, 18, size - 18, size - 18], fill=(60, 64, 70, 255))
    for k in range(4):
        a0 = k * 90 - 28
        d.pieslice([0, 0, size, size], a0, a0 + 56, fill=(40, 140, 40, 255))
        am = np.deg2rad(a0 + 28)
        x, y = c + np.cos(am) * (c - 14), c + np.sin(am) * (c - 14)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(255, 205, 60, 255))
    d.ellipse([30, 30, size - 30, size - 30], fill=(70, 220, 60, 255))
    d.ellipse([46, 46, size - 46, size - 46], fill=(110, 250, 90, 255))
    t, l = 22, 64
    d.rectangle([c - t, c - l, c + t, c + l], fill=(225, 255, 215, 255))
    d.rectangle([c - l, c - t, c + l, c + t], fill=(225, 255, 215, 255))
    im.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def panorama(name, rel, box, sun_x, cloud_x0, W=4096, top_el=32.0, span=1500, zenith=(0.34, 0.4, 0.66), ground=(0.16, 0.12, 0.12)):
    """A sky panorama (equirectangular, 2:1) from a concept painting's sky:
    the strip `box` (its bottom row on the horizon, the mountains in it)
    stretched over `span` px of the 360, its sun at u = 0.25; the rest of the
    circle from its cloud part (x >= cloud_x0) mirrored back and forth (no
    seams, no second sun); above it a blend up to `zenith`; under the
    horizon `ground`. Returns u of the sun (0.25)."""
    if ONLY and name not in ONLY:
        return
    H = W // 2
    h0 = H // 2
    t0 = int(h0 - top_el / 180.0 * H)
    band_h = h0 - t0
    src = load(rel).crop(box)
    scale = span / src.width
    S = arr(src.resize((span, band_h), Image.LANCZOS))
    cx = int((cloud_x0 - box[0]) * scale)
    C = S[:, cx:]
    segs = [S]
    total = S.shape[1]
    k = 0
    while total < W + 400:
        seg = C[:, ::-1] if k % 2 == 0 else C
        segs.append(seg)
        total += seg.shape[1]
        k += 1
    B = np.concatenate(segs, axis=1)
    # the wrap: cross-fade the band's tail into its own start
    ov = 400
    tail = B[:, W:W + ov]
    w = np.linspace(1.0, 0.0, ov)[None, :, None]
    B = B[:, :W].copy()
    B[:, :ov] = tail * w + B[:, :ov] * (1 - w)
    # put the sun at u = 0.25
    sun_col = int((sun_x - box[0]) * scale)
    B = np.roll(B, W // 4 - sun_col, axis=1)
    pano = np.zeros((H, W, 3), dtype=np.float32)
    pano[t0:h0] = B
    # above the band: the band's top colours (smoothed round) up to the zenith
    toprow = ndimage.uniform_filter1d(ndimage.uniform_filter1d(B[:12].mean(axis=0), 900, axis=0, mode="wrap"), 900, axis=0, mode="wrap")
    z = np.array(zenith, dtype=np.float32)
    for y in range(t0):
        t = (y / max(t0 - 1, 1)) ** 1.6
        pano[y] = z * (1 - t) + toprow * t
    blend = 90
    for i in range(blend):
        y = t0 + i
        t = i / blend
        pano[y] = pano[y] * t + toprow * (1 - t) * 1.0 + pano[y] * 0.0
    pano[h0:] = np.array(ground, dtype=np.float32)
    # a soft fade from the band's last rows into the ground
    for i in range(24):
        t = i / 24.0
        pano[h0 + i] = B[-1] * (1 - t) + np.array(ground) * t
    img(pano).save(os.path.join(OUT, name + ".png"))
    print("wrote", name, "sun u 0.25")


def frond(name, w=512, h=160):
    """A palm frond (the mall's palms): a curved rib, leaflets either side,
    dark at the rib to light at the tips, on transparent. Its base is at
    the left, its tip at the right."""
    if ONLY and name not in ONLY:
        return
    S = 3
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(12)
    cy = h * S * 0.5
    def rib(t):
        return (t * w * S, cy - np.sin(t * np.pi * 0.9) * h * S * 0.08)
    n = 34
    for i in range(n):
        t = 0.06 + 0.9 * i / n
        x, y = rib(t)
        ln = (np.sin(min(t, 0.85) / 0.85 * np.pi) * 0.45 + 0.08) * h * S
        for sgn in (-1, 1):
            ang = np.deg2rad(55 + 15 * t) * sgn
            ex, ey = x + np.cos(ang) * ln * 0.55 + ln * 0.25, y + np.sin(ang) * ln
            col = (int(40 + 60 * t + rng.integers(0, 20)), int(110 + 70 * t + rng.integers(0, 25)), int(30 + 20 * t), 255)
            d.polygon([(x - 6 * S, y), (ex, ey), (x + 10 * S, y)], fill=col)
    pts = [rib(t) for t in np.linspace(0, 1, 40)]
    d.line(pts, fill=(70, 95, 35, 255), width=4 * S)
    im = im.resize((w, h), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def checker(name, size=256, n=8):
    if ONLY and name not in ONLY:
        return
    yy, xx = np.mgrid[0:size, 0:size] * n // size
    c = ((xx + yy) % 2).astype(np.float32)
    a = np.dstack([c * 0.9 + 0.05] * 3)
    rng = np.random.default_rng(9)
    g = ndimage.gaussian_filter(rng.random((size, size)), 1.5)
    a *= (0.94 + 0.12 * (g - g.mean()) / g.std() * 0.3)[..., None]
    img(a).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


K1 = "Assets/Shared Basher Park kit.png"
K2 = "Assets/Shared Basher Park kit 2.png"
K3 = "Assets/Shared Basher Park kit 3.png"
K4 = "Assets/Shared Basher Park kit 4.png"
AP = "Meriden Markham Airport/"
HS = "Meriden Spartans High School/"
ML = "Meriden Square Mall/"

if __name__ == "__main__":
    # --- surfaces (kit 4 swatches; inner rects clear of the slabs' edges)
    surface("bp_concrete", K4, (150, 95, 400, 320))
    surface("bp_concrete_worn", K4, (565, 95, 805, 320))
    surface("bp_plywood_red", K4, (960, 95, 1210, 330))
    surface("bp_diamond", K4, (1310, 100, 1580, 330), keep=0.4)
    surface("bp_asphalt", K4, (90, 520, 520, 720))
    surface("bp_grass", K4, (870, 545, 1080, 740), sat=0.95)
    surface("bp_dirt", K4, (1170, 520, 1600, 730))
    # --- the ramps' plywood (the big quarter pipe's face) and steel sides
    surface("bp_plywood", K1, (575, 95, 815, 265), keep=0.3)
    painted_steel("bp_steel_side", K1, (60, 800, 460, 860))
    brushed("bp_steel")
    quad_strip("bp_paint_red", K2, ((474, 36), (472, 74), (832, 190), (836, 152)), (512, 72))
    surface("bp_paint_yellow", K2, (1492, 692, 1658, 798))
    # --- container sides (props sheet 1: the corrugation, tiled across)
    strip_tile("bp_container_blue", AP + "Props sheet 1.png", (830, 112, 965, 212), axis=1)
    strip_tile("bp_container_red", AP + "Props sheet 1.png", (1320, 118, 1475, 228), axis=1)
    strip_tile("bp_container_green", AP + "Props sheet 1.png", (1320, 118, 1475, 228), axis=1, hue=105, sat=0.5, gain=0.85)
    strip_tile("bp_container_yellow", AP + "Props sheet 1.png", (1320, 118, 1475, 228), axis=1, hue=30, gain=1.25)
    strip_tile("bp_corrugated", AP + "Props sheet 1.png", (830, 112, 965, 212), axis=1, sat=0.08, gain=1.5)
    # --- collectibles and markers (kit 3)
    for ch, box in zip("POCKET", [(35, 92, 302, 382), (298, 98, 557, 382), (562, 92, 808, 372), (838, 92, 1098, 378), (1118, 92, 1382, 382), (1398, 92, 1662, 372)]):
        cutout("bp_letter_" + ch, K3, box, 384)
    cutout("bp_laptop", K3, (28, 422, 452, 885), 384)
    cutout("bp_pad", K3, (468, 575, 862, 840), 384)
    cutout("bp_arch", K3, (852, 436, 1252, 898), 512)
    cutout("bp_chevron_marker", K3, (1256, 462, 1644, 884), 512)
    surface("bp_checker_flag", K3, (958, 520, 1180, 612), 256, sigma=60, keep=0.6, frac=0.02, size_h=128)
    # --- airport signs and props (props sheets 1 and 2: real alpha)
    for nm, box in [("a2", (12, 552, 178, 636)), ("0927", (182, 556, 298, 636)), ("b3", (298, 556, 452, 636)), ("279", (452, 556, 552, 636)),
            ("c1", (556, 556, 712, 636)), ("apron", (712, 560, 852, 636)), ("fuel", (852, 558, 988, 636))]:
        sprite("bp_sign_" + nm, AP + "Props sheet 2.png", box, 256)
    sprite("bp_chevron_sign", AP + "Props sheet 1.png", (1150, 630, 1460, 800), 384)
    sprite("bp_windsock", AP + "Props sheet 1.png", (612, 585, 905, 900), 384)
    sprite("bp_floodlight", AP + "Props sheet 2.png", (1562, 455, 1664, 712), 256)
    # --- mall (props sheet: real alpha)
    sprite("bp_foliage_a", ML + "Props sheet.png", (380, 4, 700, 168), 512)
    sprite("bp_foliage_b", ML + "Props sheet.png", (14, 3, 373, 150), 512)
    sprite("bp_foliage_c", ML + "Props sheet.png", (1434, 62, 1664, 212), 384)
    sprite("bp_carousel_horse", ML + "Props sheet.png", (1232, 532, 1500, 828), 384)
    sprite("bp_directory", ML + "Props sheet.png", (1088, 450, 1236, 856), 384)
    # --- high school (props sheet: a light backdrop, no alpha)
    helmet("bp_spartan_logo")
    face("bp_lockers", HS + "Props sheet.png", ((44, 92), (44, 388), (284, 392), (284, 90)), (512, 512))
    face("bp_trophy_case", HS + "Props sheet.png", ((1288, 92), (1288, 372), (1582, 372), (1582, 94)), (512, 480))
    face("bp_vending", HS + "Props sheet.png", ((1428, 520), (1426, 880), (1568, 872), (1570, 508)), (256, 640))
    banner("bp_spartan_banner")
    # --- mall
    triangles("bp_column_wrap")
    # --- the sunset sky (the runway painting's), for the parks' LOOK
    panorama("bp_sky_sunset", AP + "Runway and control tower.png", (0, 0, 975, 322), 195, 420)
    # --- generated
    frond("bp_palm_frond")
    recovery_pad("bp_recovery_pad")
    hazard("bp_hazard")
    checker("bp_checker")
