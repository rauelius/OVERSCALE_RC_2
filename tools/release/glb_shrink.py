#!/usr/bin/env python3
"""Shrink the pictures packed inside .glb models (Nov 24, Rauel: the Android
build, "cut down textures as far as we can"). The driver models carry their
textures inside the file (about 20 MB each); Godot's import size limit only
reaches separate picture files. Every embedded picture wider or taller than
LIMIT is scaled down (keeping its shape) and re-saved in its own format; the
model's data is rebuilt around it. Run it on a copy of the game (the Android
build tree), never on the repo.

  python3 -I tools/release/glb_shrink.py <limit> <file.glb> [...]
"""
import io
import json
import struct
import sys

from PIL import Image

Image.MAX_IMAGE_PIXELS = None


def pad(b, to=4, fill=b"\0"):
    return b + fill * ((to - len(b) % to) % to)


def shrink(path, limit):
    data = open(path, "rb").read()
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        return 0, 0
    off = 12
    js = None
    bin_chunk = b""
    while off < length:
        clen, ctype = struct.unpack_from("<I4s", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == b"JSON":
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == b"BIN\0":
            bin_chunk = chunk
        off += 8 + clen
    if js is None or len(js.get("buffers", [])) != 1:
        return 0, 0
    views = js.get("bufferViews", [])
    image_views = {}
    changed = 0
    for img in js.get("images", []):
        v = img.get("bufferView")
        if v is None:
            continue
        bv = views[v]
        raw = bin_chunk[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
        try:
            im = Image.open(io.BytesIO(raw))
            im.load()
        except Exception:
            continue
        w, h = im.size
        if max(w, h) <= limit:
            continue
        k = limit / float(max(w, h))
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
        out = io.BytesIO()
        mime = img.get("mimeType", "image/png")
        if mime == "image/jpeg":
            im.convert("RGB").save(out, "JPEG", quality=90)
        else:
            im.save(out, "PNG", optimize=True)
        image_views[v] = out.getvalue()
        changed += 1
    if not changed:
        return 0, 0
    # Rebuild the binary data with the new pictures, every view 4-byte aligned.
    new_bin = b""
    for i, bv in enumerate(views):
        raw = image_views.get(i)
        if raw is None:
            raw = bin_chunk[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
        new_bin = pad(new_bin)
        bv["byteOffset"] = len(new_bin)
        bv["byteLength"] = len(raw)
        new_bin += raw
    new_bin = pad(new_bin)
    js["buffers"][0]["byteLength"] = len(new_bin)
    jb = pad(json.dumps(js, separators=(",", ":")).encode("utf-8"), fill=b" ")
    total = 12 + 8 + len(jb) + 8 + len(new_bin)
    out = struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<I4s", len(jb), b"JSON") + jb
    out += struct.pack("<I4s", len(new_bin), b"BIN\0") + new_bin
    open(path, "wb").write(out)
    return changed, len(data) - len(out)


def main():
    limit = int(sys.argv[1])
    pics = saved = 0
    for p in sys.argv[2:]:
        c, s = shrink(p, limit)
        pics += c
        saved += s
    print("glb_shrink: %d pictures in %d models scaled to %d px; %.1f MB smaller" % (pics, len(sys.argv) - 2, limit, saved / 1e6))


if __name__ == "__main__":
    main()
