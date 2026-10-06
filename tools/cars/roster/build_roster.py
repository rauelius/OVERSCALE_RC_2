"""Build the 24 roster cars with tools/convert_car.py, from cars.json.
Usage: python3 build_roster.py <Pocket_Racing_Modular_Cars dir> <out dir> [id ...]
Region overrides per car live in tools/cars/roster/<id>_regions.json."""
import sys, json, os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
src, out = sys.argv[1], sys.argv[2]
only = set(sys.argv[3:])
cfg = json.load(open(os.path.join(HERE, "cars.json")))
for c in cfg["cars"]:
    if only and c["id"] not in only:
        continue
    cmd = ["python3", os.path.join(HERE, "..", "..", "convert_car.py"),
           os.path.join(src, "Bodies", c["file"] + ".glb"), os.path.join(out, c["id"] + ".glb"),
           "up=y", "front=-z", "tex=1024", "target_tris=24000", "wheel_tris=1600"]
    for k in ("wheel_r", "front_r", "rear_r", "front_z", "rear_z", "track_x", "belt_y", "cab_z", "wheel_inner_x"):
        if k in c:
            cmd.append("%s=%s" % (k, c[k]))
    if c["wheels"] == "modular":
        cmd += ["wheels=modular", "wheel_dir=" + os.path.join(src, "Wheels")]
    reg = os.path.join(HERE, c["id"] + "_regions.json")
    if os.path.exists(reg):
        cmd.append("regions=" + reg)
    r = subprocess.run(cmd, capture_output=True, text=True)
    lines = [l for l in (r.stdout + r.stderr).splitlines() if l.startswith(("tris", "generic", "Traceback", "  File", "Error", "ValueError", "KeyError"))]
    print(c["id"], *lines, sep="\n  ")
