"""Builds the Battlesville special-weapon toy models from downloaded print files.

usage: python3 -I tools/weapons/build_weapon_models.py <sources dir> <out dir> [name ...]

<sources dir> holds the downloads unpacked as in assets/models/weapons/SOURCES.md
(they are not in the repo: some are 100 MB print files). Each model is
turned Y-up and front -Z, reduced to a game budget with pyfqmr, coloured
like a plastic toy, centred on its bounding box (or base, for the turret),
scaled so its longest side is 1 and written as a GLB. The game scales them
to size (scripts/battle/special_models.gd).
"""
import os
import sys

import numpy as np
import pyfqmr
import trimesh

SRC, OUT = sys.argv[1], sys.argv[2]
ONLY = set(sys.argv[3:])

# Plastic toy colours (linear-ish sRGB 0-1), material name -> RGBA, metallic, roughness, emission
MATS = {
    "BeeYellow": ([1.0, 0.78, 0.08, 1], 0.0, 0.45, None),
    "BeeBlack": ([0.05, 0.04, 0.03, 1], 0.0, 0.4, None),
    "Wing": ([0.85, 0.95, 1.0, 1], 0.0, 0.2, None),
    "HeartBlack": ([0.015, 0.015, 0.018, 1], 0.1, 0.35, None),
    "MalletRed": ([0.86, 0.12, 0.1, 1], 0.0, 0.45, None),
    "MalletYellow": ([1.0, 0.78, 0.12, 1], 0.0, 0.5, None),
    "RocketWhite": ([0.93, 0.93, 0.9, 1], 0.0, 0.4, None),
    "RocketRed": ([0.88, 0.14, 0.1, 1], 0.0, 0.4, None),
    "ShellDark": ([0.13, 0.13, 0.15, 1], 0.3, 0.4, None),
    "ShellBrass": ([0.85, 0.62, 0.22, 1], 0.7, 0.35, None),
    "Ghost": ([0.75, 0.97, 1.0, 1], 0.0, 0.3, [0.25, 0.55, 0.6]),
    "Hand": ([0.72, 0.42, 1.0, 1], 0.0, 0.35, [0.3, 0.1, 0.5]),
    "HopperGreen": ([0.35, 0.78, 0.22, 1], 0.0, 0.45, None),
    "HopperDark": ([0.16, 0.42, 0.12, 1], 0.0, 0.5, None),
    "TurretGrey": ([0.32, 0.34, 0.38, 1], 0.4, 0.45, None),
    "TurretRed": ([0.85, 0.2, 0.15, 1], 0.0, 0.4, None),
    "TurretDark": ([0.12, 0.12, 0.13, 1], 0.4, 0.4, None),
    "TurretYellow": ([1.0, 0.78, 0.12, 1], 0.0, 0.45, None),
    "Wind": ([0.85, 0.88, 0.92, 1], 0.0, 0.6, None),
}

ZUP_TO_YUP = trimesh.transformations.rotation_matrix(-np.pi / 2, [1, 0, 0])  # print +Y becomes game -Z


def load(rel):
    return trimesh.load(os.path.join(SRC, rel), force="mesh")


def simplify(m, target):
    if len(m.faces) <= target:
        return m
    s = pyfqmr.Simplify()
    s.setMesh(m.vertices, m.faces)
    s.simplify_mesh(target_count=int(target), aggressiveness=7, preserve_border=True, verbose=False)
    v, f, _ = s.getMesh()
    return trimesh.Trimesh(v, f)


def split_faces(m, mask):
    """Two meshes: faces where mask is True, and the rest."""
    a = m.submesh([np.nonzero(mask)[0]], append=True) if mask.any() else None
    b = m.submesh([np.nonzero(~mask)[0]], append=True) if (~mask).any() else None
    return a, b


def write(name, groups, pivot="center", yaw=0.0, scale_ref=None, rots=()):
    """groups: list of (material, mesh in print coordinates). Returns the scale used."""
    meshes = []
    for mat, m in groups:
        m = m.copy()
        m.apply_transform(ZUP_TO_YUP)
        for axis, deg in tuple(rots) + ((("y", yaw),) if yaw else ()):
            m.apply_transform(trimesh.transformations.rotation_matrix(np.radians(deg), {"x": [1, 0, 0], "y": [0, 1, 0], "z": [0, 0, 1]}[axis]))
        meshes.append((mat, m))
    allv = np.vstack([m.vertices for _, m in meshes])
    lo, hi = allv.min(0), allv.max(0)
    centre = (lo + hi) / 2
    if pivot == "base":
        centre[1] = lo[1]
    scale = scale_ref if scale_ref else 1.0 / (hi - lo).max()
    scene = trimesh.Scene()
    tris = 0
    for mat, m in meshes:
        m.apply_translation(-centre)
        m.apply_scale(scale)
        m = trimesh.graph.smooth_shade(m, angle=np.radians(40))
        col, metal, rough, emit = MATS[mat]
        pbr = trimesh.visual.material.PBRMaterial(name=mat, baseColorFactor=col, metallicFactor=metal, roughnessFactor=rough, emissiveFactor=emit)
        m.visual = trimesh.visual.TextureVisuals(material=pbr)
        scene.add_geometry(m, node_name=mat, geom_name=mat)
        tris += len(m.faces)
    os.makedirs(OUT, exist_ok=True)
    scene.export(os.path.join(OUT, name + ".glb"))
    print(f"{name}: {tris} triangles, {len(meshes)} parts")
    return scale


def by_material(parts):
    """Merge (material, mesh) pairs that share a material."""
    d = {}
    for mat, m in parts:
        d.setdefault(mat, []).append(m)
    return [(k, trimesh.util.concatenate(v)) for k, v in d.items()]


def build_bee():
    m = load("Amelia bee/files/_Bee.stl")
    parts = sorted(m.split(only_watertight=False), key=lambda p: -len(p.faces))
    out = []
    for i, p in enumerate(parts):
        if i == 0:
            mat, budget = "BeeYellow", 3600
        elif i in (1, 2):
            mat, budget = "BeeBlack", 700
        else:
            mat, budget = "BeeBlack", 120
        out.append((mat, simplify(p, budget)))
    write("bee", by_material(out), yaw=180)   # its face was toward print -Y


def build_heart():
    # Printed lying flat and turned 45 degrees: stand it up, lobes up, facing -Z.
    write("heart", [("HeartBlack", load("Tabithas heart/files/Heart.stl"))], rots=(("y", 45), ("x", 90)))


def build_hammer():
    m = load("Tyrones Hammer/files/THWACK-V2.stl")
    c = m.triangles_center
    head, handle = split_faces(m, c[:, 0] < m.bounds[0][0] + 0.3 * m.extents[0])
    # The head is at -X: turn it so the handle runs along +Z (toward the camera)
    # and the head is at the far end (-Z); the striking face points down later.
    write("hammer", [("MalletRed", head), ("MalletYellow", handle)], yaw=-90)


def build_rocket():
    m = simplify(load("Chase Rockets/files/Mosquito.stl"), 5000)
    c = m.triangles_center
    ax = m.bounds.mean(0)
    r = np.hypot(c[:, 0] - ax[0], c[:, 1] - ax[1])
    top = c[:, 2] > m.bounds[1][2] - 0.18 * m.extents[2]
    red = (r > 0.16 * m.extents[:2].max()) | top
    a, b = split_faces(m, red)
    write("rocket", [("RocketRed", a), ("RocketWhite", b)], rots=(("x", -90),))   # nose to -Z


def build_shell():
    m = simplify(load("Noah Cannon Shell/files/1.5.stl"), 3000)
    c = m.triangles_center
    a, b = split_faces(m, c[:, 2] < m.bounds[0][2] + 0.3 * m.extents[2])
    write("shell", [("ShellBrass", a), ("ShellDark", b)], rots=(("x", -90),))   # nose to -Z


def build_ghost():
    write("ghost", [("Ghost", simplify(load("Ghost Family/files/ghost.stl"), 4000))])


def build_hand():
    m = load("Hand by Teak/files/hand.stl")
    m = sorted(m.split(only_watertight=False), key=lambda p: -len(p.faces))[0]
    # Fingers up, palm to +Z as printed: lay it palm-down, fingers to -Z.
    write("hand", [("Hand", simplify(m, 5000))], rots=(("x", 90), ("y", 180)))


def _flip_xy_to_upright(m):
    """Print parts lying on their side (profile in the print XY plane): turn
    the profile's Y into print Z (up), so ZUP_TO_YUP stands them up."""
    m.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [1, 0, 0]))
    return m


def build_hopper():
    """Samantha's Hopper Drone: the Singing Grasshopper kit's two body halves
    joined, with the two hind legs on its sides (the mechanism parts left out)."""
    b1 = load("Singing Grasshopper/files/GrasshopperBody1.stl")
    b2 = load("Singing Grasshopper/files/GrasshopperBody2.stl")
    b1.apply_translation([0, -b1.bounds.mean(0)[1], 0])
    b2.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [1, 0, 0]))  # mirror twice = turn over
    b2.apply_translation([0, -b2.bounds.mean(0)[1], 0])
    parts = [("HopperGreen", b1), ("HopperGreen", b2)]
    for side, f in ((1, "GrasshopperHindLegs1.stl"), (-1, "GrasshopperHindLegs2.stl")):
        leg = load("Singing Grasshopper/files/" + f)
        c = leg.bounds.mean(0)
        leg.apply_translation(-c)
        if side < 0:
            leg.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [1, 0, 0]))
        leg.apply_translation([-60.0, 0.0, side * (b1.extents[2] + leg.extents[2] * 0.5)])
        parts.append(("HopperDark", leg))
    for i, (mat, m) in enumerate(parts):
        parts[i] = (mat, _flip_xy_to_upright(m))
    write("hopper", by_material(parts), yaw=float(os.environ.get("HOPPER_YAW", "90")))


def build_turret():
    """Vincenzo's Auto-Turret: an original toy turret made from simple shapes
    (no downloaded parts). Base: a squat grey drum on three feet. Head: a red
    dome with a yellow band and twin dark barrels. Built in the print files'
    axes (Z up, front +Y) so write() turns it like the others. Two files that
    share one scale and pivot on their base."""
    C = trimesh.creation
    R = trimesh.transformations.rotation_matrix
    def at(m, x=0.0, y=0.0, z=0.0, rx=0.0, rz=0.0):
        if rx:
            m.apply_transform(R(np.radians(rx), [1, 0, 0]))
        if rz:
            m.apply_transform(R(np.radians(rz), [0, 0, 1]))
        m.apply_translation([x, y, z])
        return m
    base = [at(C.cylinder(radius=0.46, height=0.22, sections=40), z=0.11),
            at(C.cylinder(radius=0.36, height=0.16, sections=40), z=0.30)]
    for k in range(3):
        a_ = 90 + k * 120
        foot = at(C.box([0.14, 0.34, 0.1]), y=0.5, z=0.05)
        foot.apply_transform(R(np.radians(a_ - 90), [0, 0, 1]))
        base.append(foot)
    dome = C.icosphere(subdivisions=3, radius=0.34)
    dome = dome.submesh([np.nonzero(dome.triangles_center[:, 2] > -0.02)[0]], append=True)   # top half; its open base sits on the head drum
    head_red = [at(C.cylinder(radius=0.34, height=0.12, sections=40), z=0.06), at(dome, z=0.12)]
    band = at(C.cylinder(radius=0.35, height=0.05, sections=40), z=0.13)
    barrels = [at(C.box([0.36, 0.16, 0.14]), y=0.24, z=0.24)]
    for sx in (-0.11, 0.11):
        barrels.append(at(C.cylinder(radius=0.055, height=0.62, sections=20), x=sx, y=0.40, z=0.24, rx=-90))
        barrels.append(at(C.cylinder(radius=0.075, height=0.07, sections=20), x=sx, y=0.70, z=0.24, rx=-90))
    base_m = trimesh.util.concatenate(base)
    head = [("TurretRed", trimesh.util.concatenate(head_red)), ("TurretYellow", band),
            ("TurretDark", trimesh.util.concatenate(barrels))]
    write("turret_base", [("TurretGrey", base_m)], pivot="base", scale_ref=1.0)
    write("turret_head", head, pivot="base", scale_ref=1.0)


def build_whirl():
    """One ring of Olivia's tornado: "Whirlwind Effect" by kamionero. The game
    stacks several, growing upward, each spinning at its own speed."""
    m = simplify(load("Whirlwind Effect/files/Whirlwind.stl"), 3500)
    write("whirl", [("Wind", m)])


BUILDERS = {"bee": build_bee, "heart": build_heart, "hammer": build_hammer, "rocket": build_rocket,
            "shell": build_shell, "ghost": build_ghost, "hand": build_hand,
            "hopper": build_hopper, "turret": build_turret, "whirl": build_whirl}

if __name__ == "__main__":
    for n, f in BUILDERS.items():
        if not ONLY or n in ONLY:
            f()
