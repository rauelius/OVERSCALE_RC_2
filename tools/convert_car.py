"""Convert an STL car (e.g. from an image-to-3D tool) into a game-ready GLB.

What it does:
  1. Reduces the triangle count (AI/3D-print meshes are far too dense).
  2. Rotates it to Godot's convention (Y up, front of the car toward -Z).
  3. Cuts the four wheels out as separate pieces (Wheel_FL/FR/RL/RR) with
     their pivot at the axle, so the game can spin and steer them.
  4. Colors it by region (paint, glass, tires, rims, lights, underbody),
     each as its own material so you can recolor in Godot.

Usage: python3 convert_car.py input.stl output.glb [settings as key=value]
Settings (defaults suit a car whose STL is Z-up with the front at -Y):
  up=z front=-y  target_tris=26000  paint=0.95,0.36,0.07
  wheel_r=auto  wheel_inner_x=auto
"""
import sys
import numpy as np
import trimesh
import fast_simplification
from trimesh.visual.material import PBRMaterial

args = dict(a.split("=", 1) for a in sys.argv[3:])
SRC, DST = sys.argv[1], sys.argv[2]
TARGET = int(args.get("target_tris", 26000))
PAINT = [float(c) for c in args.get("paint", "0.95,0.36,0.07").split(",")]

mesh = trimesh.load(SRC)
mesh.update_faces(mesh.nondegenerate_faces())
mesh.remove_unreferenced_vertices()
# Drop tiny stray fragments (AI meshes often have a few loose triangles).
parts = mesh.split(only_watertight=False)
mesh = max(parts, key=lambda p: len(p.faces))

# ---- 1. reduce
if len(mesh.faces) > TARGET:
    v, f = fast_simplification.simplify(mesh.vertices.astype(np.float32), mesh.faces.astype(np.int64),
                                        target_reduction=1.0 - TARGET / len(mesh.faces))
    mesh = trimesh.Trimesh(v, f, process=True)

# ---- 2. orient: Godot wants Y up and the car's front toward -Z.
up = args.get("up", "z")
front = args.get("front", "-y")
v = mesh.vertices.copy()
if up == "z" and front == "-y":
    # (x, y, z) -> (-x, z, y): a proper rotation (no mirroring).
    v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)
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
mesh = trimesh.Trimesh(v, mesh.faces, process=False)
length = np.ptp(v[:, 2])

# ---- 3. find the wheels from where the car touches the ground
contact = v[v[:, 1] < 0.012 * length]
centers = {}
for side, sx in (("L", -1), ("R", 1)):
    for end, sz in (("F", -1), ("R", 1)):
        q = contact[(np.sign(contact[:, 0]) == sx) & (np.sign(contact[:, 2]) == sz)]
        if len(q) == 0:
            sys.exit("could not find wheel %s%s" % (end, side))
        centers[end + side] = np.array([q[:, 0].mean(), 0.0, q[:, 2].mean()])
outer_x = np.abs(v[:, 0]).max()
inner_x = float(args.get("wheel_inner_x", 0)) or min(np.abs(contact[:, 0]).min(), outer_x * 0.6)
r = float(args.get("wheel_r", 0)) or 0.095 * length
for k in centers:
    centers[k][1] = r
    centers[k][0] = np.sign(centers[k][0]) * (inner_x + outer_x) / 2

# Smooth out the lumpy surface AI meshes have (Taubin keeps the size).
# Done after finding the wheels so the ground-contact points stay exact.
trimesh.smoothing.filter_taubin(mesh, lamb=0.5, nu=-0.53, iterations=int(args.get("smooth", 2)))
v = mesh.vertices
faces = mesh.faces
fv = v[faces]                           # (n, 3, 3)
fc = fv.mean(1)
fn = mesh.face_normals
label = np.full(len(faces), "paint", dtype=object)
wheel_of = np.full(len(faces), "", dtype=object)
for k, c in centers.items():
    dyz = np.linalg.norm(fv[:, :, [1, 2]] - c[[1, 2]], axis=2)
    inside = (dyz.max(1) < r * 1.03) & (np.abs(fv[:, :, 0]).min(1) > inner_x * 0.92) & (np.sign(fc[:, 0]) == np.sign(c[0]))
    wheel_of[inside] = k
    rad = np.linalg.norm(fc[inside][:, [1, 2]] - c[[1, 2]], axis=1)
    lab = np.where(rad < r * 0.64, "rim", "tire")
    label[inside] = lab

# ---- 4. color the body by region
body = wheel_of == ""
y, z, ax = fc[:, 1], fc[:, 2], np.abs(fc[:, 0])
H = v[:, 1].max()
# Cabin: the stretch of the car where the roof is high.
zs = np.linspace(v[:, 2].min(), v[:, 2].max(), 60)
roof = np.array([v[np.abs(v[:, 2] - s) < length / 60, 1].max(initial=0) for s in zs])
cabin = zs[roof > H * 0.84]
cab_lo, cab_hi = cabin.min(), cabin.max()
belt = H * float(args.get("belt", 0.67))
# Windows: high on the cabin, facing sideways/forward/back (not the roof),
# and set in from the widest part of the body at that height.
half_w = np.array([np.abs(v[np.abs(v[:, 1] - yy) < 0.02 * H, 0]).max(initial=0) for yy in fc[:, 1]])
glass = body & (y > belt) & (y < H * 0.95) & (np.abs(fn[:, 1]) < 0.8) & (z > cab_lo) & (z < cab_hi) \
	& ((ax < half_w * 0.975) | (np.abs(fn[:, 2]) > 0.45))
label[glass] = "glass"
under = body & ((fn[:, 1] < -0.55) | (y < 0.09 * H))
label[under & (label == "paint")] = "under"
zmin, zmax = v[:, 2].min(), v[:, 2].max()
head = body & (z < zmin + 0.09 * length) & (fn[:, 2] < -0.45) & (y > 0.33 * H) & (y < 0.56 * H) & (ax > 0.35 * outer_x)
label[head] = "headlight"
grille = body & (z < zmin + 0.06 * length) & (fn[:, 2] < -0.45) & (y < 0.33 * H) & (ax < 0.55 * outer_x)
label[grille & (label == "paint")] = "under"
tail = body & (z > zmax - 0.09 * length) & (fn[:, 2] > 0.45) & (y > 0.45 * H) & (y < 0.7 * H) & (ax > 0.3 * outer_x)
label[tail] = "taillight"

mats = {
    "paint": PBRMaterial(name="Paint", baseColorFactor=PAINT + [1.0], metallicFactor=0.35, roughnessFactor=0.32),
    "glass": PBRMaterial(name="Glass", baseColorFactor=[0.06, 0.08, 0.11, 1.0], metallicFactor=0.6, roughnessFactor=0.08),
    "tire": PBRMaterial(name="Tire", baseColorFactor=[0.05, 0.05, 0.055, 1.0], metallicFactor=0.0, roughnessFactor=0.9),
    "rim": PBRMaterial(name="Rim", baseColorFactor=[0.72, 0.74, 0.78, 1.0], metallicFactor=0.9, roughnessFactor=0.25),
    "under": PBRMaterial(name="Trim", baseColorFactor=[0.09, 0.09, 0.1, 1.0], metallicFactor=0.1, roughnessFactor=0.7),
    "headlight": PBRMaterial(name="Headlight", baseColorFactor=[1.0, 0.97, 0.88, 1.0], emissiveFactor=[0.9, 0.85, 0.7], roughnessFactor=0.2),
    "taillight": PBRMaterial(name="Taillight", baseColorFactor=[0.9, 0.05, 0.05, 1.0], emissiveFactor=[0.8, 0.02, 0.02], roughnessFactor=0.3),
}


def piece(face_mask, offset=None):
    sub = mesh.submesh([np.nonzero(face_mask)[0]], append=True, repair=False)
    if offset is not None:
        sub.vertices = sub.vertices - offset
    return sub


scene = trimesh.Scene()
scene.add_geometry(trimesh.Trimesh(), node_name="root_dummy") if False else None
for lab, mat in mats.items():
    mask = body & (label == lab)
    if mask.any():
        g = piece(mask)
        g.visual = trimesh.visual.TextureVisuals(material=mat)
        scene.add_geometry(g, node_name="Body_" + mat.name, geom_name="Body_" + mat.name)
for k, c in centers.items():
    wname = "Wheel_" + k
    tf = trimesh.transformations.translation_matrix(c)
    scene.graph.update(frame_to=wname, frame_from=scene.graph.base_frame, matrix=tf)
    for lab in ("tire", "rim"):
        mask = (wheel_of == k) & (label == lab)
        if mask.any():
            g = piece(mask, offset=c)
            g.visual = trimesh.visual.TextureVisuals(material=mats[lab])
            scene.add_geometry(g, node_name="%s_%s" % (wname, lab), geom_name="%s_%s" % (wname, lab), parent_node_name=wname)

scene.export(DST)
counts = {lab: int((label == lab).sum()) for lab in mats}
print("tris %d  length %.3f  wheel r %.3f  centers %s" % (len(faces), length, r, {k: c.round(3).tolist() for k, c in centers.items()}))
print("faces by region:", counts, " wheel faces:", int((wheel_of != "").sum()))
