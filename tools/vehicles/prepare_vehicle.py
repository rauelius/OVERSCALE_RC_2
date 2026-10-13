#!/usr/bin/env python3
"""Turns a driver-car GLB from ChatGPT into the game's roster-car layout.

The roster cars (assets/cars/roster/*.glb) have their parts at the top of the
scene and four empty Hub_FL/FR/RL/RR nodes whose uniform scale is the old
wheel radius; RCRig (scripts/rc_rig.gd) builds the chassis, arms, shocks and
tyres from those. The car-sheet models can arrive differently, so this:

  1. removes a single wrapper root node, folding its transform into its
     children (translation, uniform scale; a rotated wrapper is refused);
  2. for each Hub_*: measures the wheel mesh(es) under it, removes them, and
     sets the hub's scale to the wheel radius (keeps the wheels, as separate
     "Model_Wheel_*" nodes, only with --keep-wheels, hidden from RCRig);
  3. drops any nodes named on --drop (fnmatch patterns, e.g. "Shock_*");
  4. reports the size, so the front (-Z) and the length can be checked.

Nothing else changes: meshes, materials, shape keys, extras and animations
are kept byte for byte. Usage:

  python3 -I tools/vehicles/prepare_vehicle.py IN.glb OUT.glb [--drop "A*,B"]
"""
import fnmatch
import json
import struct
import sys

import numpy as np


def read_glb(path):
    d = open(path, "rb").read()
    assert d[:4] == b"glTF", "not a GLB"
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    rest = d[20 + n:]
    binchunk = b""
    if len(rest) >= 8:
        blen = struct.unpack("<I", rest[:4])[0]
        binchunk = rest[8:8 + blen]
    return j, binchunk


def write_glb(path, j, binchunk):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    binchunk += b"\0" * ((4 - len(binchunk) % 4) % 4)
    total = 12 + 8 + len(js) + (8 + len(binchunk) if binchunk else 0)
    out = struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<I4s", len(js), b"JSON") + js
    if binchunk:
        out += struct.pack("<I4s", len(binchunk), b"BIN\0") + binchunk
    open(path, "wb").write(out)


def quat_to_mat(q):
    x, y, z, w = q
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def local_matrix(nd):
    if "matrix" in nd:
        return np.array(nd["matrix"], dtype=float).reshape(4, 4).T
    m = np.eye(4)
    s = np.array(nd.get("scale", [1, 1, 1]), dtype=float)
    m[:3, :3] = quat_to_mat(nd.get("rotation", [0, 0, 0, 1])) * s
    m[:3, 3] = nd.get("translation", [0, 0, 0])
    return m


def mesh_bounds(j, mi, xf):
    """World-space AABB of a mesh's POSITION min/max corners under xf."""
    lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
    for pr in j["meshes"][mi]["primitives"]:
        a = j["accessors"][pr["attributes"]["POSITION"]]
        mn, mx = np.array(a["min"]), np.array(a["max"])
        for cx in (mn[0], mx[0]):
            for cy in (mn[1], mx[1]):
                for cz in (mn[2], mx[2]):
                    p = xf @ np.array([cx, cy, cz, 1.0])
                    lo = np.minimum(lo, p[:3])
                    hi = np.maximum(hi, p[:3])
    return lo, hi


def subtree_bounds(j, i, parent_xf):
    xf = parent_xf @ local_matrix(j["nodes"][i])
    nd = j["nodes"][i]
    lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
    if "mesh" in nd:
        a, b = mesh_bounds(j, nd["mesh"], xf)
        lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    for c in nd.get("children", []):
        a, b = subtree_bounds(j, c, xf)
        lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    return lo, hi


def remove_nodes(j, doomed):
    """Deletes node indices (and their subtrees) and renumbers references."""
    nodes = j["nodes"]
    gone = set()

    def mark(i):
        gone.add(i)
        for c in nodes[i].get("children", []):
            mark(c)
    for i in doomed:
        mark(i)
    for a in j.get("animations", []):
        for ch in a["channels"]:
            if ch["target"].get("node") in gone:
                raise SystemExit("refusing: an animation targets removed node %s" % nodes[ch["target"]["node"]].get("name"))
    if any(set(s.get("joints", [])) & gone for s in j.get("skins", [])):
        raise SystemExit("refusing: a skin uses a removed node")
    remap, keep = {}, []
    for i, nd in enumerate(nodes):
        if i not in gone:
            remap[i] = len(keep)
            keep.append(nd)
    for nd in keep:
        if "children" in nd:
            nd["children"] = [remap[c] for c in nd["children"] if c in remap]
            if not nd["children"]:
                del nd["children"]
    for s in j["scenes"]:
        s["nodes"] = [remap[c] for c in s["nodes"] if c in remap]
    for a in j.get("animations", []):
        for ch in a["channels"]:
            ch["target"]["node"] = remap[ch["target"]["node"]]
    for s in j.get("skins", []):
        s["joints"] = [remap[x] for x in s["joints"]]
        if "skeleton" in s:
            s["skeleton"] = remap[s["skeleton"]]
    j["nodes"] = keep


def main():
    args = sys.argv[1:]
    if len(args) < 2:
        print(__doc__)
        sys.exit(1)
    src, dst = args[0], args[1]
    drop = []
    if "--drop" in args:
        drop = [p.strip() for p in args[args.index("--drop") + 1].split(",") if p.strip()]
    j, binchunk = read_glb(src)
    nodes = j["nodes"]
    scene = j["scenes"][j.get("scene", 0)]

    # 1. A single wrapper root: fold it into its children.
    if len(scene["nodes"]) == 1 and "mesh" not in nodes[scene["nodes"][0]]:
        w = nodes[scene["nodes"][0]]
        r = w.get("rotation", [0, 0, 0, 1])
        if max(abs(r[0]), abs(r[1]), abs(r[2])) > 1e-6 or "matrix" in w:
            raise SystemExit("refusing: the wrapper root is rotated; fix the export instead")
        s = w.get("scale", [1, 1, 1])
        if max(s) - min(s) > 1e-6:
            raise SystemExit("refusing: the wrapper root scale is not uniform")
        k = s[0]
        t = np.array(w.get("translation", [0, 0, 0]), dtype=float)
        kids = w.get("children", [])
        for c in kids:
            nd = nodes[c]
            nd["translation"] = list(map(float, np.array(nd.get("translation", [0, 0, 0])) * k + t))
            nd["scale"] = [float(v * k) for v in nd.get("scale", [1, 1, 1])]
        print("folded wrapper root %r (scale %.4f, move %s) into %d nodes" % (w.get("name"), k, list(np.round(t, 4)), len(kids)))
        scene["nodes"] = kids
        w["children"] = []
        remove_nodes(j, [nodes.index(w)])
        nodes = j["nodes"]

    # 2. Hubs: measure and remove the wheels, scale = wheel radius.
    byname = {nd.get("name"): i for i, nd in enumerate(nodes)}
    doomed = []
    for k in ["FL", "FR", "RL", "RR"]:
        hi_ = byname.get("Hub_" + k)
        if hi_ is None:
            raise SystemExit("missing Hub_" + k)
        hub = nodes[hi_]
        if hub.get("children"):
            lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
            for c in hub["children"]:
                a, b = subtree_bounds(j, c, np.eye(4))
                lo, hi = np.minimum(lo, a), np.maximum(hi, b)
            hub_s = np.array(hub.get("scale", [1, 1, 1]), dtype=float)
            radius = float((hi[1] - lo[1]) * 0.5 * hub_s[1])
            print("Hub_%s: wheel radius %.4f (wheel %s), wheel removed" % (k, radius, [nodes[c].get("name") for c in hub["children"]]))
            doomed += hub["children"]
            hub["children"] = []
            del hub["children"]
            hub["scale"] = [radius, radius, radius]
        else:
            print("Hub_%s: no wheel under it; scale kept %s" % (k, hub.get("scale")))
    # 3. --drop patterns.
    for i, nd in enumerate(nodes):
        if any(fnmatch.fnmatch(nd.get("name", ""), p) for p in drop):
            doomed.append(i)
            print("dropped", nd.get("name"))
    if doomed:
        remove_nodes(j, doomed)
        nodes = j["nodes"]

    # 4. Report the size.
    lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        a, b = subtree_bounds(j, r, np.eye(4))
        lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    size = hi - lo
    print("size x %.3f  y %.3f  z %.3f  (z is the length; front is -Z: min z %.3f, max z %.3f)" % (size[0], size[1], size[2], lo[2], hi[2]))
    write_glb(dst, j, binchunk)
    print("wrote", dst)


if __name__ == "__main__":
    main()
