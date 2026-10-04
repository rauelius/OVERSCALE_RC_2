"""Convert a car mesh (STL, or an untextured GLB from an image-to-3D tool such
as Tripo) into a game-ready GLB.

What it does:
  1. Cleans it up: drops loose specks, fixes flipped triangles.
  2. Rotates it to Godot's convention (Y up, front of the car toward -Z) and
     scales it to length 1.
  3. Colors it by region (paint, glass, trim, lights). Regions are worked out
     on the full-detail mesh and cleaned up so their edges are smooth.
  4. Reduces the triangle count (AI meshes are far too dense for a game)
     and paints the region colors into textures, so color edges stay crisp.
  5. Cuts the four wheels out as separate pieces (Wheel_FL/FR/RL/RR) with
     their pivot at the axle, so the game can spin and steer them.
The body is one material ("Body"); its texture's alpha marks the paint, so
the game can recolor the paint (RCCar > Paint Color) without touching the
rest. Wheels use the Tire and Rim materials.

Usage: python3 convert_car.py input.(stl|glb|obj) output.glb [key=value ...]
  up=z front=-y      which way the input faces (a Tripo .glb is up=y front=+z)
  target_tris=26000  triangle budget (wheel_tris=2400 of it per wheel)
  regions=file.json  hand-placed region boxes for this car (see
                     tools/cars/slice_runner_regions.json). Without it, a
                     generic guess is used.
  tex=2048           texture size
  smooth=0           Taubin smoothing passes (2 helps lumpy meshes)
  min_part=12        drop loose bits smaller than this many triangles
  pip install trimesh fast-simplification xatlas scipy pillow   (needed once)
  wheel_r= wheel_inner_x=   override wheel detection (in car lengths)
"""
import sys
import json
import numpy as np
import trimesh
import fast_simplification
import xatlas
from PIL import Image, ImageDraw
from scipy import ndimage
from matplotlib.path import Path
from scipy.spatial import cKDTree
from trimesh.visual.material import PBRMaterial

args = dict(a.split("=", 1) for a in sys.argv[3:])
SRC, DST = sys.argv[1], sys.argv[2]
TARGET = int(args.get("target_tris", 26000))
# Paint is baked in this color; the game's paint shader swaps it for the car's
# Paint Color (it must match bake_color in shaders/car_paint.gdshader).
PAINT = [0.95, 0.36, 0.07]

# ---- 1. load and clean
mesh = trimesh.load(SRC)
if isinstance(mesh, trimesh.Scene):
    mesh = mesh.to_geometry()           # .glb/.gltf: merge all nodes
mesh = trimesh.Trimesh(mesh.vertices, mesh.faces, process=True)
mesh.update_faces(mesh.nondegenerate_faces())
mesh.remove_unreferenced_vertices()
parts = mesh.split(only_watertight=False)
keep = [p for p in parts if len(p.faces) >= int(args.get("min_part", 12))]
mesh = trimesh.util.concatenate(keep) if len(keep) > 1 else max(parts, key=lambda p: len(p.faces))
# AI meshes often have patches wound inside-out, which the game would cull.
trimesh.repair.fix_normals(mesh, multibody=True)

# ---- 2. orient: Godot wants Y up and the car's front toward -Z.
up = args.get("up", "z")
front = args.get("front", "-y")
v = mesh.vertices.copy()
if up == "z" and front == "-y":
    v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)   # proper rotation, no mirroring
elif up == "z" and front == "+y":
    v = np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)
elif up == "y" and front == "-z":
    pass
elif up == "y" and front == "+z":
    v = np.stack([-v[:, 0], v[:, 1], -v[:, 2]], 1)
else:
    sys.exit("unsupported up/front combination")
v[:, 1] -= v[:, 1].min()               # sit on the ground
v[:, 0] -= (v[:, 0].min() + v[:, 0].max()) / 2
v[:, 2] -= (v[:, 2].min() + v[:, 2].max()) / 2
v /= np.ptp(v[:, 2])                   # length 1, so region boxes are in car lengths
hi = trimesh.Trimesh(v, mesh.faces, process=False)

# ---- 3. find the wheels from where the car touches the ground
# Each corner's lowest point is its tire (they don't all touch y = 0 exactly).
centers, bottoms, contacts = {}, {}, []
for side, sx in (("L", -1), ("R", 1)):
    for end, sz in (("F", -1), ("R", 1)):
        q = v[(np.sign(v[:, 0]) == sx) & (np.sign(v[:, 2]) == sz) & (np.abs(v[:, 2]) > 0.1) & (np.abs(v[:, 2]) < 0.45)]
        if len(q) == 0:
            sys.exit("could not find wheel %s%s" % (end, side))
        q = q[q[:, 1] < q[:, 1].min() + 0.012]
        contacts.append(q)
        bottoms[end + side] = q[:, 1].min()
        centers[end + side] = np.array([q[:, 0].mean(), 0.0, q[:, 2].mean()])
contact = np.concatenate(contacts)
outer_x = np.abs(v[:, 0]).max()
inner_x = float(args.get("wheel_inner_x", 0)) or min(np.abs(contact[:, 0]).min(), outer_x * 0.6)
r = float(args.get("wheel_r", 0)) or 0.095
for end in "FR":                       # left and right share an axle
    zc = (centers[end + "L"][2] + centers[end + "R"][2]) / 2
    yb = (bottoms[end + "L"] + bottoms[end + "R"]) / 2
    for side in "LR":
        centers[end + side][2] = zc
        bottoms[end + side] = yb
for k in centers:
    centers[k][1] = bottoms[k] + r
    centers[k][0] = np.sign(centers[k][0]) * (inner_x + outer_x) / 2


def wheel_labels(fv, fc):
    """Which wheel each face belongs to ("" = body) and tire/rim for wheel faces."""
    wheel_of = np.full(len(fv), "", dtype=object)
    part = np.full(len(fv), "", dtype=object)
    for k, c in centers.items():
        dyz = np.linalg.norm(fv[:, :, [1, 2]] - c[[1, 2]], axis=2)
        inside = (dyz.max(1) < r * 1.03) & (np.abs(fv[:, :, 0]).min(1) > inner_x * 0.92) \
            & (np.sign(fc[:, 0]) == np.sign(c[0]))
        wheel_of[inside] = k
        rad = np.linalg.norm(fc[inside][:, [1, 2]] - c[[1, 2]], axis=1)
        part[inside] = np.where(rad < r * 0.64, "rim", "tire")
    return wheel_of, part


# ---- 4. color the body by region, on the full-detail mesh
fv, fc, fn = hi.triangles, hi.triangles_center, hi.face_normals
H = v[:, 1].max()
label = np.full(len(fc), "paint", dtype=object)
y, z, ax = fc[:, 1], fc[:, 2], np.abs(fc[:, 0])

if "regions" in args:
    # Hand-placed boxes, applied in order (later rules win). Each rule:
    # {"label": "glass", "y": [lo, hi], "z": [..], "ax": [..] (distance from
    #  the center line), "nx_abs"/"ny"/"nz": [..] (which way the face points),
    #  "poly_axy": [[ax, y], ...] or "circle_axy": [ax, y, r] (shapes as seen
    #  from the front or back),
    #  "only": "paint" (only change faces that currently have this label)}
    vals = {"y": y, "z": z, "ax": ax, "nx_abs": np.abs(fn[:, 0]), "ny": fn[:, 1], "nz": fn[:, 2]}
    for rule in json.load(open(args["regions"]))["rules"]:
        m = np.ones(len(fc), bool)
        for key, arr in vals.items():
            if key in rule:
                m &= (arr >= rule[key][0]) & (arr <= rule[key][1])
        if "poly_axy" in rule:              # outline drawn in (ax, y) as seen from front/back
            m &= Path(rule["poly_axy"]).contains_points(np.c_[ax, y])
        if "circle_axy" in rule:            # [ax, y, radius]
            cx, cy, cr = rule["circle_axy"]
            m &= (ax - cx) ** 2 + (y - cy) ** 2 <= cr * cr
        if "only" in rule:
            m &= label == rule["only"]
        label[m] = rule["label"]
else:
    # Generic guess: works for an ordinary car shape, rough at the edges.
    zs = np.linspace(-0.5, 0.5, 60)
    roof = np.array([v[np.abs(v[:, 2] - s) < 1 / 60, 1].max(initial=0) for s in zs])
    cabin = zs[roof > H * 0.84]
    cab_lo, cab_hi = cabin.min(), cabin.max()
    belt = H * float(args.get("belt", 0.67))
    ybins = np.linspace(0, H, 50)
    wbin = np.array([np.abs(v[np.abs(v[:, 1] - yy) < 0.02 * H, 0]).max(initial=0) for yy in ybins])
    half_w = np.interp(y, ybins, wbin)
    glass = (y > belt) & (y < H * 0.95) & (np.abs(fn[:, 1]) < 0.8) & (z > cab_lo) & (z < cab_hi) \
        & ((ax < half_w * 0.975) | (np.abs(fn[:, 2]) > 0.45))
    label[glass] = "glass"
    label[((fn[:, 1] < -0.55) | (y < 0.09 * H)) & (label == "paint")] = "trim"
    label[(z < -0.41) & (fn[:, 2] < -0.45) & (y > 0.33 * H) & (y < 0.56 * H) & (ax > 0.35 * outer_x)] = "headlight"
    label[(z < -0.44) & (fn[:, 2] < -0.45) & (y < 0.33 * H) & (ax < 0.55 * outer_x) & (label == "paint")] = "trim"
    label[(z > 0.41) & (fn[:, 2] > 0.45) & (y > 0.45 * H) & (y < 0.7 * H) & (ax > 0.3 * outer_x)] = "taillight"

# Clean up ragged edges: each face takes the most common label among itself
# and its neighbors, a few times over.
names = ["paint", "glass", "trim", "headlight", "taillight"]
li = np.array([names.index(s) for s in label])
adj = hi.face_adjacency
for _ in range(int(args.get("clean", 6))):
    votes = np.zeros((len(li), len(names)))
    votes[np.arange(len(li)), li] += 1.5
    np.add.at(votes, (adj[:, 0], li[adj[:, 1]]), 1)
    np.add.at(votes, (adj[:, 1], li[adj[:, 0]]), 1)
    li = votes.argmax(1)

# ---- 5. reduce: the body in one go (keeps the shape best), each wheel part
# on its own so the rims keep their spokes.
WHEEL_TRIS = int(args.get("wheel_tris", 2400))   # per wheel, tire + rim


def reduce(mask, target):
    sub = hi.submesh([np.nonzero(mask)[0]], append=True, repair=False)
    if len(sub.faces) > target:
        vv, ff = fast_simplification.simplify(sub.vertices.astype(np.float32), sub.faces.astype(np.int64),
                                              target_reduction=1.0 - target / len(sub.faces))
        sub = trimesh.Trimesh(vv, ff, process=True)
    if int(args.get("smooth", 0)):
        trimesh.smoothing.filter_taubin(sub, lamb=0.5, nu=-0.53, iterations=int(args["smooth"]))
    return sub


wheel_of, wpart = wheel_labels(fv, fc)
lo = reduce(wheel_of == "", TARGET - 4 * WHEEL_TRIS)

hi_tree = cKDTree(fc)
hi_area = hi.area_faces
COS_CREASE = np.cos(np.radians(40))


def corner_mesh(lo, offset=None):
    """A reduced mesh, with normals borrowed from the
    full-detail mesh (the reduced mesh's own look lumpy). A corner only
    borrows from detail faces pointing within 40 degrees of its own face, so
    creases stay sharp. Returns (vertices, faces, normals)."""
    tri = lo.triangles
    fnorm = lo.face_normals
    corners = tri.reshape(-1, 3)
    _, nb = hi_tree.query(corners, k=24)
    nn = fn[nb]
    own = np.repeat(fnorm, 3, axis=0)
    w = hi_area[nb] * (np.einsum("ckj,cj->ck", nn, own) > COS_CREASE)
    vn = np.einsum("ck,ckj->cj", w, nn)
    ln = np.linalg.norm(vn, axis=1)
    vn = np.where(ln[:, None] > 1e-9, vn / np.maximum(ln, 1e-9)[:, None], own)
    key = np.c_[np.round(corners, 6), np.round(vn, 3)]
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    verts = corners[first] - (0 if offset is None else offset)
    return verts, inv.reshape(-1, 3), vn[first]


# ---- 6. paint the body's colors into textures (crisp edges at any triangle size)
# Per region: color, metallic, roughness, glow.
LOOK = {
    "paint":     (PAINT,              0.3, 0.3,  (0, 0, 0)),
    "glass":     ((0.05, 0.07, 0.1),  0.5, 0.06, (0, 0, 0)),
    "trim":      ((0.08, 0.08, 0.09), 0.1, 0.65, (0, 0, 0)),
    "headlight": ((1.0, 0.97, 0.88),  0.0, 0.2,  (0.9, 0.85, 0.7)),
    "taillight": ((0.9, 0.05, 0.05),  0.0, 0.3,  (0.8, 0.02, 0.02)),
}
RES = int(args.get("tex", 2048))
bv, bf, bn = corner_mesh(lo)
atlas = xatlas.Atlas()
atlas.add_mesh(bv.astype(np.float32), bf.astype(np.uint32), bn.astype(np.float32))
pack = xatlas.PackOptions()
pack.resolution = RES
pack.padding = 4
pack.bilinear = True
atlas.generate(xatlas.ChartOptions(), pack)
vmap, bf2, uv = atlas[0]
bv2, bn2 = bv[vmap], bn[vmap]

# Which triangle covers each texel: draw triangle ids, then grow each chart
# a few texels so filtering never pulls in the background.
idimg = Image.new("I", (RES, RES), 0)
draw = ImageDraw.Draw(idimg)
uvp = np.c_[uv[:, 0], 1.0 - uv[:, 1]] * (RES - 1)   # image rows run top-down
for t, (a, b, c) in enumerate(bf2):
    draw.polygon([tuple(uvp[a]), tuple(uvp[b]), tuple(uvp[c])], fill=t + 1)
ids = np.array(idimg, dtype=np.int64)
empty = ids == 0
dist, (iy, ix) = ndimage.distance_transform_edt(empty, return_indices=True)
grow = empty & (dist <= 6)
ids[grow] = ids[iy[grow], ix[grow]]
py, px = np.nonzero(ids)
tid = ids[py, px] - 1
# Barycentric coordinates of each texel center -> a point on the body.
A, B, C = uvp[bf2[tid, 0]], uvp[bf2[tid, 1]], uvp[bf2[tid, 2]]
P = np.c_[px, py].astype(float)
v0, v1, v2 = B - A, C - A, P - A
den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]
den = np.where(np.abs(den) < 1e-12, 1e-12, den)
bb = (v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / den
bc = (v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / den
ba = 1 - bb - bc
pos = ba[:, None] * bv2[bf2[tid, 0]] + bb[:, None] * bv2[bf2[tid, 1]] + bc[:, None] * bv2[bf2[tid, 2]]
_, near = hi_tree.query(pos)
tex_lab = li[near]
col = np.zeros((RES, RES, 4), np.float32)
orm = np.ones((RES, RES, 3), np.float32)
emi = np.zeros((RES, RES, 3), np.float32)
for i, nm in enumerate(names):
    rgb, met, rough, glow = LOOK[nm]
    s = tex_lab == i
    col[py[s], px[s], :3] = rgb
    col[py[s], px[s], 3] = 1.0 if nm == "paint" else 0.0   # alpha = "this is paint" mask
    orm[py[s], px[s], 1] = rough
    orm[py[s], px[s], 2] = met
    emi[py[s], px[s]] = glow
to_img = lambda a, mode: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), mode)
body_mat = PBRMaterial(name="Body", baseColorFactor=[1.0, 1.0, 1.0, 1.0], metallicFactor=1.0, roughnessFactor=1.0,
                       baseColorTexture=to_img(col, "RGBA"), metallicRoughnessTexture=to_img(orm, "RGB"),
                       emissiveTexture=to_img(emi, "RGB"), emissiveFactor=[1.0, 1.0, 1.0],
                       alphaMode="OPAQUE", doubleSided=True)
body_mesh = trimesh.Trimesh(bv2, bf2, vertex_normals=bn2, process=False,
                            visual=trimesh.visual.TextureVisuals(uv=uv, material=body_mat))

scene = trimesh.Scene()
scene.add_geometry(body_mesh, node_name="Body", geom_name="Body")
wheel_mats = {
    "tire": PBRMaterial(name="Tire", baseColorFactor=[0.06, 0.06, 0.065, 1.0], metallicFactor=0.0, roughnessFactor=0.9, doubleSided=True),
    "rim": PBRMaterial(name="Rim", baseColorFactor=[0.75, 0.76, 0.8, 1.0], metallicFactor=0.8, roughnessFactor=0.3, doubleSided=True),
}
for k, c in centers.items():
    wname = "Wheel_" + k
    scene.graph.update(frame_to=wname, frame_from=scene.graph.base_frame,
                       matrix=trimesh.transformations.translation_matrix(c))
    for lab, mat in wheel_mats.items():
        mask = (wheel_of == k) & (wpart == lab)
        if mask.any():
            share = mask.sum() / max(1, (wheel_of == k).sum())
            wv, wf, wn = corner_mesh(reduce(mask, max(100, int(WHEEL_TRIS * share))), offset=c)
            g = trimesh.Trimesh(wv, wf, vertex_normals=wn, process=False,
                                visual=trimesh.visual.TextureVisuals(material=mat))
            scene.add_geometry(g, node_name="%s_%s" % (wname, lab), geom_name="%s_%s" % (wname, lab), parent_node_name=wname)

scene.export(DST, include_normals=True)
counts = {nm: int((li == i).sum()) for i, nm in enumerate(names)}
total = len(bf2) + sum(len(g.faces) for n, g in scene.geometry.items() if n.startswith("Wheel"))
print("tris %d (body %d)  wheel r %.3f  centers %s" % (total, len(bf2), r, {k: c.round(3).tolist() for k, c in centers.items()}))
print("detail faces by region:", counts)
print("In Godot, after the first import: select %s_0.png, turn off Fix Alpha Border, Reimport."
      % DST.rsplit("/", 1)[-1].rsplit(".", 1)[0])
