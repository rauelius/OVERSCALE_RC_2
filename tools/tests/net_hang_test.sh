#!/usr/bin/env bash
# Online Basher Park Hang-Out test (Nov 8): a host and JOINERS joiners
# (copies of the game on this computer) in one park.
#   PARK=airport RUN_SECONDS=40 JOINERS=1 tools/tests/net_hang_test.sh
# Exit 0 when every copy got the results, they agree on every player's
# score and the order, they started and ended together, the others' cars
# were ghosts that moved smoothly, and no script errors.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
JOINERS=${JOINERS:-1}
export PARK=${PARK:-airport} RUN_SECONDS=${RUN_SECONDS:-40} MAX=${MAX:-150}
export PLAYERS=$((JOINERS + 1))
DRIVERS=(samantha noah amelia chase)
mkdir -p $OUTDIR/home0
HOME=$OUTDIR/home0 NET=host DRIVER=${DRIVERS[0]} OUT=$OUTDIR/host.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_hang_test.gd > $OUTDIR/host.log 2>&1 &
PIDS=($!)
sleep 4
for i in $(seq 1 $JOINERS); do
  mkdir -p $OUTDIR/home$i
  HOME=$OUTDIR/home$i JOIN_NO=$i NET=join DRIVER=${DRIVERS[$i]} OUT=$OUTDIR/join$i.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_hang_test.gd > $OUTDIR/join$i.log 2>&1 &
  PIDS+=($!)
  sleep 1
done
for p in "${PIDS[@]}"; do wait $p; done
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|SCRIPT ERROR\|ERROR:\|at: " $f | grep -v "NET RESULT\|resources still in use" | head -12 | sed "s|^|$(basename $f .log): |"
done
python3 - "$OUTDIR" "$JOINERS" <<'EOF'
import json, sys, os, glob
d, n = sys.argv[1], int(sys.argv[2])
bad = 0
for f in glob.glob(os.path.join(d, "*.log")):
    errs = [l for l in open(f, errors="replace") if "SCRIPT ERROR" in l]
    if errs:
        print("%s: %d script errors" % (os.path.basename(f), len(errs))); bad += 1
try:
    sides = [json.load(open(os.path.join(d, "host.json")))] + [json.load(open(os.path.join(d, "join%d.json" % i))) for i in range(1, n + 1)]
except Exception as e:
    print("NET_HANG_TEST FAIL: missing results", e); sys.exit(1)
h = sides[0]
for s in sides:
    print("%s: ok=%s go=%.2f end=%.2f results=%s snaps_in=%s events=%s" % (s["role"], s["ok"], s.get("go", -1), s.get("end", -1), s.get("results"), s.get("snaps_in"), s.get("events_in")))
    if not s["ok"]:
        bad += 1
    if s.get("results") != h.get("results"):
        print("   <-- different results"); bad += 1
    if abs(s.get("go", -9) - h.get("go", 9)) > 0.05:
        print("   <-- started apart"); bad += 1
    if abs(s.get("end", -9) - h.get("end", 9)) > 0.3:
        print("   <-- ended apart"); bad += 1
    for gid, g in s.get("ghosts", {}).items():
        line = "   ghost %s: layer %d mask %d, %d hops in %d frames" % (gid, g["layer"], g["mask"], g["hops"], g["frames"])
        if g["layer"] != 0 or g["mask"] != 0:
            line += " <-- NOT A GHOST"; bad += 1
        if g["frames"] < 100 or g["hops"] > g["frames"] * 0.02:
            line += " <-- JERKY OR STILL"; bad += 1
        print(line)
scores = [r[1] for r in h.get("results", [])]
if len(scores) != n + 1 or scores != sorted(scores, reverse=True) or min(scores) <= 0:
    print("the results should rank everyone by score, all above 0: %s" % scores); bad += 1
print("NET_HANG_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
