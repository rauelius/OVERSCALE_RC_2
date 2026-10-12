"""Sprank Drone (race drone with cam gimbal) by mwilmar, Thingiverse 2540161,
CC BY. Turns the assembled print STL into a game GLB (Oct 12, 2026):
drops the screws, colours the parts, cuts the detail down, and makes the
four propellers spin-able nodes Rotor_FL/FR/RL/RR (pivot on the motor axis).
Game spec: Y up, front -Z, sitting on y = 0, length (front to back) 1.
Usage: python3 -I build_sprank.py <Sp_drone_all_w_component.stl> <out.glb>"""
import sys
import numpy as np
import trimesh
import pyfqmr

src, out = sys.argv[1], sys.argv[2]
m = trimesh.load(src)
m.merge_vertices()
parts = m.split(only_watertight=False)


def to_game(v):
    # STL: Z up, front toward -Y (the camera end). Game: Y up, front -Z.
    return np.column_stack([-v[:, 0], v[:, 2], v[:, 1]])


def mat(name, rgb, metal=0.0, rough=0.5):
    return trimesh.visual.material.PBRMaterial(name=name, baseColorFactor=list(rgb) + [1.0],
                                               metallicFactor=metal, roughnessFactor=rough)


MATS = {
    "Paint": mat("Paint", (0.95, 0.42, 0.08), 0.1, 0.35),     # body: orange
    "Arms": mat("Arms", (0.13, 0.13, 0.15), 0.1, 0.55),       # arms: graphite
    "Cover": mat("Cover", (0.92, 0.92, 0.9), 0.0, 0.45),       # top cover: off-white
    "Motor": mat("Motor", (0.7, 0.72, 0.75), 0.9, 0.3),        # motors: aluminium
    "Prop": mat("Prop", (0.06, 0.06, 0.07), 0.0, 0.4),         # props: black
    "Camera": mat("Camera", (0.05, 0.05, 0.06), 0.2, 0.3),     # gimbal + camera
    "Inner": mat("Inner", (0.2, 0.22, 0.25), 0.3, 0.6),        # battery, boards
}


def cluster(mesh, cell):
    """Vertex clustering: snap vertices to a grid of `cell` mm and merge them.
    It closes the print model's hundreds of tiny vent and screw holes, which
    the edge-collapse simplifier can't remove."""
    key = np.floor(mesh.vertices / cell).astype(np.int64)
    uniq, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    sums = np.zeros((len(uniq), 3))
    np.add.at(sums, inv, mesh.vertices)
    counts = np.bincount(inv, minlength=len(uniq))[:, None]
    f = inv[mesh.faces]
    keep = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])
    out = trimesh.Trimesh(sums / counts, f[keep], process=True)
    out.update_faces(out.unique_faces())
    return out


def simplify(mesh, target, cell=None, border=False):
    if cell:
        mesh = cluster(mesh, cell)
    if len(mesh.faces) <= target:
        return mesh
    s = pyfqmr.Simplify()
    s.setMesh(mesh.vertices, mesh.faces)
    s.simplify_mesh(target_count=target, aggressiveness=7, preserve_border=border, verbose=False)
    v, f, _ = s.getMesh()
    return trimesh.Trimesh(v, f, process=True)


def make_prop(p):
    """A simple two-blade propeller the size of the print model's (its own
    blades are full of holes), centred on the hub, in STL axes (Z up)."""
    b = p.bounds
    c = (b[0] + b[1]) / 2
    # Clear of the body (its sides are at x = +-46 mm; the motors at +-97).
    span = min(b[1][0] - b[0][0], 2.0 * (abs(c[0]) - 46.0 - 6.0))
    parts = [trimesh.creation.cylinder(radius=6.0, height=8.0, sections=12)]
    for s in (-1, 1):
        blade = trimesh.creation.box(extents=(span * 0.47, 13.0, 1.6))
        blade.apply_transform(trimesh.transformations.rotation_matrix(s * 0.25, (1, 0, 0)))
        blade.apply_translation((s * span * 0.25, 0, 1.0))
        parts.append(blade)
    m = trimesh.util.concatenate(parts)
    m.apply_translation((c[0], c[1], b[1][2] - 5.0))
    return m


groups = {k: [] for k in MATS}
props = []
for p in parts:
    b = p.bounds
    e = b[1] - b[0]
    c = (b[0] + b[1]) / 2
    n = len(p.faces)
    if e.max() < 4.0:
        continue                                   # screws and nuts
    if e[0] > 100 and e[2] < 50 and abs(c[0]) > 60:
        props.append(make_prop(p))                 # 150 mm propellers
    elif e[0] < 35 and e[1] < 35 and abs(c[0]) > 60:
        groups["Motor"].append(simplify(p, 800, cell=0.4))
    elif n > 100000:                               # the body shell with its arms
        body = simplify(p, 22000, border=True)   # (collapsing its open edges made spikes)
        cx = np.abs(body.triangles_center[:, 0])
        arm = cx > 48.0
        groups["Arms"].append(body.submesh([np.where(arm)[0]], append=True))
        groups["Paint"].append(body.submesh([np.where(~arm)[0]], append=True))
    elif c[1] < -20:                               # the camera gimbal out front
        groups["Camera"].append(simplify(p, 2500, cell=0.25))
    elif c[2] > 90 and e[0] > 60:                  # top cover
        groups["Cover"].append(simplify(p, 700, cell=0.4))
    else:
        groups["Inner"].append(simplify(p, max(80, min(800, n // 10)), cell=0.5))

length = None
scene = trimesh.Scene()
allv = np.vstack([to_game(g.vertices) for k in groups for g in groups[k]] + [to_game(p.vertices) for p in props])
lo, hi = allv.min(0), allv.max(0)
scale = 1.0 / (hi[2] - lo[2])                       # front-to-back length 1
centre = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])


def place(v):
    return (to_game(v) - centre) * scale


for k, lst in groups.items():
    if not lst:
        continue
    g = trimesh.util.concatenate(lst)
    mesh = trimesh.Trimesh(place(g.vertices), g.faces, process=True)
    mesh = trimesh.graph.smooth_shade(mesh, angle=np.radians(30))   # hard edges stay hard
    mesh.visual = trimesh.visual.TextureVisuals(material=MATS[k])
    scene.add_geometry(mesh, node_name="Body_" + k, geom_name="Body_" + k)

tris = sum(len(g.faces) for g in scene.geometry.values())
for p in props:
    q = p
    v = place(q.vertices)
    pivot = np.array([(v[:, 0].min() + v[:, 0].max()) / 2, v[:, 1].mean(), (v[:, 2].min() + v[:, 2].max()) / 2])
    side = "L" if pivot[0] < 0 else "R"
    end = "F" if pivot[2] < 0 else "R"
    mesh = trimesh.Trimesh(v - pivot, q.faces, process=False)
    mesh.visual = trimesh.visual.TextureVisuals(material=MATS["Prop"])
    name = "Rotor_" + end + side
    tf = np.eye(4)
    tf[:3, 3] = pivot
    scene.add_geometry(mesh, node_name=name, geom_name="Propeller_" + end + side, transform=tf)
    tris += len(q.faces)

scene.export(out)
b = scene.bounds
print("saved", out, "triangles", tris, "size", (b[1] - b[0]).round(3), "min y", round(b[0][1], 3))
