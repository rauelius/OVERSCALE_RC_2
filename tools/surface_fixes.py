#!/usr/bin/env python3
"""(Nov 9, Rauel: flashing polygons) Gathers the SURFACE_FIX lines printed by
tools/tests/surface_report.gd (run with FIX=1) into assets/surface_fixes.json,
which scripts/surface_fix.gd applies when a level loads.
  python3 tools/surface_fixes.py <report outputs...>
Scenes in the outputs replace their old entries; the rest are kept."""
import json, sys, os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "surface_fixes.json")
data = {}
if os.path.exists(OUT):
    data = json.load(open(OUT))
n = 0
for f in sys.argv[1:]:
    for line in open(f, errors="replace"):
        if line.startswith("SURFACE_FIX "):
            d = json.loads(line[len("SURFACE_FIX "):])
            fixes = {p: [[round(v, 7) for v in t] for t in ts] for p, ts in d["fixes"].items()}
            if fixes:
                data[d["scene"]] = fixes
            else:
                data.pop(d["scene"], None)
            n += len(fixes)
json.dump(data, open(OUT, "w"), separators=(",", ":"), sort_keys=True)
print("surface fixes: %d meshes in %d scenes (this run: %d)" % (sum(len(v) for v in data.values()), len(data), n))
