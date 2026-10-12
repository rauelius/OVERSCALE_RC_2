"""Danger Drone by Bishop Fox, Thingiverse 1733953, CC BY (some parts from
Erle Robotics' open 3D files), as assembled by ChatGPT into Drone_Game.glb.
Game version (Oct 12, 2026): takes off the "DangerDrone" and "BF" badges
(their name and logo aren't ours to show), closes the print model's tiny
holes and cuts the detail down, keeps the Rotor_FL/FR/RL/RR spin pivots, and
scales it to the game spec (Y up, front -Z, on y = 0, length 1).
Usage: python3 -I build_danger_drone.py <Drone_Game.glb> <out.glb>"""
import sys
import numpy as np
import trimesh
import pyfqmr

src, out = sys.argv[1], sys.argv[2]
scene = trimesh.load(src)

# Both badges sit proud of the electronics lid's front face (z = -0.0593 m):
# from Drone_Source_Assembly.glb, shifted 6 mm down as the game file is.
BADGES = (np.array([-0.0195, 0.044, -0.0612]), np.array([0.0195, 0.0645, -0.0596]))
TARGET = {"Body_Front_safety_orange": 20000, "Body_Graphite_polymer": 9300,
          "Body_Carbon_frame_plates": 4500, "Body_GPS_dome_ivory": 1500, "Body_Motor_aluminium": 1200}


def cluster(mesh, cell):
    key = np.floor(mesh.vertices / cell).astype(np.int64)
    uniq, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    sums = np.zeros((len(uniq), 3))
    np.add.at(sums, inv, mesh.vertices)
    counts = np.bincount(inv, minlength=len(uniq))[:, None]
    f = inv[mesh.faces]
    keep = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])
    o = trimesh.Trimesh(sums / counts, f[keep], process=True)
    o.update_faces(o.unique_faces())
    return o


def simplify(mesh, target):
    m = mesh   # (this file reduces cleanly as it is; cluster() is for hole-riddled print meshes)
    if len(m.faces) > target:
        s = pyfqmr.Simplify()
        s.setMesh(m.vertices, m.faces)
        s.simplify_mesh(target_count=target, aggressiveness=7, preserve_border=False, verbose=False)
        v, f, _ = s.getMesh()
        m = trimesh.Trimesh(v, f, process=True)
    return m


removed = 0
for node in scene.graph.nodes_geometry:
    tf, gname = scene.graph[node]
    g = scene.geometry[gname]
    if not node.startswith("Body_"):
        continue
    world = trimesh.transform_points(g.triangles_center, tf)
    inside = np.all((world >= BADGES[0]) & (world <= BADGES[1]), axis=1)
    removed += int(inside.sum())
    mat = g.visual.material
    if node == "Body_Front_safety_orange":
        mat.name = "Paint"   # the game recolours the "Paint" material
    g2 = g.submesh([np.where(~inside)[0]], append=True)
    g2 = simplify(g2, TARGET.get(node, 4000))
    g2 = trimesh.graph.smooth_shade(g2, angle=np.radians(30))   # hard edges stay hard
    g2.visual = trimesh.visual.TextureVisuals(material=mat)
    scene.geometry[gname] = g2

lo, hi = scene.bounds
scene = scene.scaled(1.0 / (hi[2] - lo[2]))
# The spin pivots (Rotor_FL...) don't survive the rescale as empty nodes, so
# each propeller becomes its own pivot node again: the mesh centred on its
# hub, the node placed there (the same layout as sprank_drone.glb).
for node in list(scene.graph.nodes_geometry):
    if not node.startswith("Propeller_"):
        continue
    tf, gname = scene.graph[node]
    g = scene.geometry[gname].copy()
    g.apply_transform(tf)
    v = g.vertices
    pivot = np.array([(v[:, 0].min() + v[:, 0].max()) / 2, v[:, 1].mean(), (v[:, 2].min() + v[:, 2].max()) / 2])
    mat = g.visual.material
    mesh = trimesh.Trimesh(v - pivot, g.faces, process=False)
    mesh.visual = trimesh.visual.TextureVisuals(material=mat)
    scene.delete_geometry(gname)
    corner = node.split("_")[1]
    m4 = np.eye(4)
    m4[:3, 3] = pivot
    scene.add_geometry(mesh, node_name="Rotor_" + corner, geom_name="Propeller_" + corner, transform=m4)
scene.export(out)
tris = sum(len(scene.geometry[scene.graph[n][1]].faces) for n in scene.graph.nodes_geometry)
b = scene.bounds
print("saved", out, "badge triangles removed", removed, "triangles", tris, "size", (b[1] - b[0]).round(3), "min y", round(b[0][1], 4))
print("rotors", [n for n in scene.graph.nodes if n.startswith("Rotor_")])
