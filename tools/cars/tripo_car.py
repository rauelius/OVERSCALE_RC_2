#!/usr/bin/env python3
"""Turn one of Rauel's Tripo car shells into a game car (Oct 29, 2026).

  python3 tools/cars/tripo_car.py <in.glb> <out.glb> paint=r,g,b [front=+z] [flip_pitch=1] [hubs=zf,zr,r]

Rauel's new cars (Oct 27: Six-Seven Xpress, Mr. Lumpy, Blood Hornet, Silx
Strider, The Establishment, Sliver & Road) come from Tripo: one mesh, one
textured material (base colour, metal/rough and normal maps, 2048 px),
about 37,000 triangles, length 1, wheel-less with open arches. The mesh is
kept exactly as it is; this only adds what the game needs around it:

  - a "Body" node holding the mesh, turned so the front faces -Z (Tripo
    faces +Z), levelled (Tripo tips them nose-down a few degrees, measured
    on the rocker panels between the arches), centred, its lowest point on
    y = 0;
  - four empty Hub_FL / FR / RL / RR nodes in the wheel arches (found on the
    car's flanks: where the side has no surface low down), their scale the
    arch radius, for the RC rig (scripts/rc_rig.gd) to build the chassis
    and wheels around;
  - the paint: the base colour texture's alpha marks the paint (texture
    colours near `paint`, the body colour), and the Body node's extras say
    `paint_bake` (the paint's real average colour), so the game's paint
    shader can recolour it in the garage (Car.make_paintable).

Prints the hubs and the paint colour found; check_tripo_cars.gd renders them.
"""
import io
import json
import math
import struct
import sys

import numpy as np
from PIL import Image

MAX_TEX = 2048
## How much lightness counts in the paint match (colour counts 1). Grey and
## silver paints need more, or the dark glass and trim match too (lw=).
LW = 0.45


def read_glb(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    o = 20 + n
    bl = struct.unpack("<I", b[o:o + 4])[0]
    return j, bytearray(b[o + 8:o + 8 + bl])


def write_glb(path, j, bin_):
    while len(bin_) % 4:
        bin_ += b"\0"
    j["buffers"] = [{"byteLength": len(bin_)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(bin_)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_)
    open(path, "wb").write(out)


def accessor(j, bin_, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    arr = np.frombuffer(bytes(bin_[off:off + a["count"] * n * np.dtype(dt).itemsize]), dtype=dt)
    return arr.reshape(a["count"], n) if n > 1 else arr


def image_of(j, bin_, tex_index):
    im = j["images"][j["textures"][tex_index]["source"]]
    bv = j["bufferViews"][im["bufferView"]]
    off = bv.get("byteOffset", 0)
    return Image.open(io.BytesIO(bytes(bin_[off:off + bv["byteLength"]])))


def add_image(j, bin_, tex_index, png_bytes):
    """Point texture `tex_index` at a new PNG appended to the buffer."""
    while len(bin_) % 4:
        bin_ += b"\0"
    off = len(bin_)
    bin_ += png_bytes
    j["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(png_bytes)})
    j["images"].append({"bufferView": len(j["bufferViews"]) - 1, "mimeType": "image/png"})
    j["textures"][tex_index]["source"] = len(j["images"]) - 1


def profile(v, half_w, bins=100, y_cap=0.3):
    """Lowest point of the outer flank in each slice along z (front at -z)."""
    # The flank is measured slice by slice (its own width there), so a car
    # with wings or flares wider at one end (Blood Hornet) still shows its
    # arches at the narrow end.
    low = v[v[:, 1] < y_cap]
    edges = np.linspace(-0.5, 0.5, bins + 1)
    prof = np.full(bins, np.nan)
    for i in range(bins):
        s = low[(low[:, 2] >= edges[i]) & (low[:, 2] < edges[i + 1])]
        if len(s) < 8:
            continue
        local = np.percentile(np.abs(s[:, 0]), 99.0)
        m = s[np.abs(s[:, 0]) > 0.8 * min(local, half_w)]
        if len(m):
            prof[i] = m[:, 1].min()
    return (edges[:-1] + edges[1:]) * 0.5, prof


def low_half_width(v):
    low = v[v[:, 1] < 0.12]
    return float(np.percentile(np.abs(low[:, 0]), 99.0))


def arches(zc, prof):
    """The two biggest runs where the flank is open low down: [(z0, z1, top)]."""
    ok = ~np.isnan(prof)
    base = np.nanpercentile(prof, 20)
    high = ok & (prof > base + 0.035)
    runs = []
    i = 0
    while i < len(high):
        if high[i]:
            k = i
            while k + 1 < len(high) and high[k + 1]:
                k += 1
            if k - i >= 3:
                runs.append((zc[i], zc[k], float(np.nanmax(prof[i:k + 1]))))
            i = k + 1
        else:
            i += 1
    runs.sort(key=lambda r: r[1] - r[0], reverse=True)
    return sorted(runs[:2], key=lambda r: r[0])


def srgb_to_lab(rgb):
    c = np.where(rgb > 0.04045, ((rgb + 0.055) / 1.055) ** 2.4, rgb / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def lab_distance(lab, ref):
    d = lab - ref
    return np.sqrt((LW * d[..., 0]) ** 2 + d[..., 1] ** 2 + d[..., 2] ** 2)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    args = dict(a.split("=", 1) for a in sys.argv[3:])
    hint = np.array([float(x) for x in args["paint"].split(",")])
    global LW
    LW = float(args.get("lw", LW))
    j, bin_ = read_glb(src)
    prim = j["meshes"][0]["primitives"][0]
    v = accessor(j, bin_, prim["attributes"]["POSITION"]).astype(np.float64)
    uv = accessor(j, bin_, prim["attributes"]["TEXCOORD_0"]).astype(np.float64)

    # Turn: Tripo's front (+z) to the game's (-z).
    turn = math.pi if args.get("front", "+z") == "+z" else 0.0
    rot_y = np.array([[math.cos(turn), 0, math.sin(turn)], [0, 1, 0], [-math.sin(turn), 0, math.cos(turn)]])
    w = v @ rot_y.T
    # Level: the rocker panels (the flank's low line between the arches).
    hw = low_half_width(w)
    zc, prof = profile(w, hw)
    ar = arches(zc, prof)
    pitch = 0.0
    # (Nov 5) With hubs= by hand the arches weren't trusted, so neither is
    # a pitch measured between them (Grey's pickup came out tipped 4 degrees).
    if len(ar) == 2 and "hubs" not in args:
        mid = (zc > ar[0][1] + 0.03) & (zc < ar[1][0] - 0.03) & ~np.isnan(prof)
        if mid.sum() >= 4:
            slope = np.polyfit(zc[mid], prof[mid], 1)[0]
            pitch = math.atan(slope)        # the rocker's rise toward +z (the back)
    # (Turning about X by +pitch lowers the back: y' = y cos - z sin.)
    rot_x = np.array([[1, 0, 0], [0, math.cos(pitch), -math.sin(pitch)], [0, math.sin(pitch), math.cos(pitch)]])
    rot = rot_x @ rot_y
    w = v @ rot.T
    lo, hi = w.min(0), w.max(0)
    centre = np.array([(lo[0] + hi[0]) * 0.5, lo[1], (lo[2] + hi[2]) * 0.5])
    w -= centre
    scale = 1.0 / (w[:, 2].max() - w[:, 2].min())
    w *= scale

    # Hubs, measured again on the levelled car.
    hw = low_half_width(w)
    zc, prof = profile(w, hw)
    hubs = {}
    if "hubs" in args:
        # (Nov 3) Cars whose skirts hide the arches (Winona's Brew Bruiser):
        # hubs=<front z>,<rear z>,<radius> by hand (car length 1, front at
        # -z), the wheels standing on the ground.
        zf, zr, r = (float(x) for x in args["hubs"].split(","))
        for end, z in (("F", zf), ("R", zr)):
            for side, sx in (("L", -1.0), ("R", 1.0)):
                hubs[end + side] = [sx * hw * 0.92, r, z, r]
    else:
        ar = arches(zc, prof)
        if len(ar) != 2:
            sys.exit("found %d arches, not 2 (give hubs=<front z>,<rear z>,<radius>)" % len(ar))
        for end, (z0, z1, top) in zip(["F", "R"], ar):
            r = (z1 - z0) * 0.5
            y = top - r
            for side, sx in (("L", -1.0), ("R", 1.0)):
                hubs[end + side] = [sx * hw * 0.92, y, (z0 + z1) * 0.5, r]

    # Paint: texture colours near the hint, sampled where the mesh uses it.
    base = image_of(j, bin_, j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]).convert("RGB")
    if max(base.size) > MAX_TEX:
        base = base.resize((MAX_TEX, MAX_TEX), Image.LANCZOS)
    px = np.asarray(base).astype(np.float64) / 255.0
    h_, w_ = px.shape[:2]
    samp = px[np.clip((uv[:, 1] % 1.0) * h_, 0, h_ - 1).astype(int), np.clip((uv[:, 0] % 1.0) * w_, 0, w_ - 1).astype(int)]
    lab_s = srgb_to_lab(samp)
    near = lab_distance(lab_s, srgb_to_lab(hint)) < 22.0
    if near.sum() < 50:
        sys.exit("paint colour %s not found on the car" % args["paint"])
    paint = np.median(samp[near], axis=0)
    lab = srgb_to_lab(px)
    d = lab_distance(lab, srgb_to_lab(paint))
    lo_d, hi_d = float(args.get("near", 14.0)), float(args.get("far", 26.0))
    mask = np.clip((hi_d - d) / (hi_d - lo_d), 0.0, 1.0)
    rgba = np.dstack([px, mask])
    out = Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA")
    buf = io.BytesIO()
    out.save(buf, "PNG", optimize=True)
    add_image(j, bin_, j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"], buf.getvalue())
    j["materials"][0]["name"] = "Body"

    # Nodes: Body (the mesh, turned, levelled, centred) and the hubs.
    m3 = rot * scale
    t = -centre * scale
    mat = [m3[0, 0], m3[1, 0], m3[2, 0], 0, m3[0, 1], m3[1, 1], m3[2, 1], 0,
           m3[0, 2], m3[1, 2], m3[2, 2], 0, t[0], t[1], t[2], 1]
    body = {"name": "Body", "mesh": 0, "matrix": [float(x) for x in mat],
            "extras": {"paint_bake": [round(float(c), 4) for c in paint], "per_axle_track": True}}
    nodes = [body]
    for k in ["FL", "FR", "RL", "RR"]:
        x, y, z, r = hubs[k]
        nodes.append({"name": "Hub_" + k, "translation": [float(x), float(y), float(z)], "scale": [float(r)] * 3})
    j["nodes"] = nodes
    j["scenes"] = [{"nodes": list(range(len(nodes)))}]
    j["scene"] = 0
    # The pictures go next to the model as their own files, named by what
    # they are (<model>_body.png, _rm.jpg, _normal.png), so they're stored
    # once (Godot would otherwise keep a copy inside the model and another
    # beside it). The model points at them.
    import os
    stem = os.path.splitext(os.path.basename(dst))[0]
    folder = os.path.dirname(os.path.abspath(dst))
    mat0 = j["materials"][0]
    roles = {mat0["pbrMetallicRoughness"]["baseColorTexture"]["index"]: "body",
             mat0["pbrMetallicRoughness"]["metallicRoughnessTexture"]["index"]: "rm",
             mat0["normalTexture"]["index"]: "normal"}
    images = []
    for ti, role in roles.items():
        im = j["images"][j["textures"][ti]["source"]]
        bv = j["bufferViews"][im["bufferView"]]
        off = bv.get("byteOffset", 0)
        data = bytes(bin_[off:off + bv["byteLength"]])
        ext = "png" if im.get("mimeType") == "image/png" else "jpg"
        name = "%s_%s.%s" % (stem, role, ext)
        open(os.path.join(folder, name), "wb").write(data)
        images.append({"uri": name, "name": role})
        j["textures"][ti]["source"] = len(images) - 1
    j["images"] = images
    # Repack the buffer: only the mesh data is left in it.
    views = j["bufferViews"]
    live = sorted({a["bufferView"] for a in j["accessors"]})
    new_bin = bytearray()
    vmap = {}
    for vi in live:
        bv = dict(views[vi])
        off = bv.get("byteOffset", 0)
        while len(new_bin) % 4:
            new_bin += b"\0"
        data = bin_[off:off + bv["byteLength"]]
        bv["byteOffset"] = len(new_bin)
        new_bin += data
        vmap[vi] = len(vmap)
        views[vi] = bv
    j["bufferViews"] = [views[vi] for vi in live]
    for a in j["accessors"]:
        a["bufferView"] = vmap[a["bufferView"]]
    write_glb(dst, j, new_bin)
    print("%s: pitch %.2f deg, paint %s (%.0f%% of the texture), hubs %s" % (
        dst, math.degrees(pitch), "#%02x%02x%02x" % tuple(int(c * 255) for c in paint), mask.mean() * 100,
        {k: [round(x, 3) for x in h] for k, h in hubs.items()}))


main()
