#!/usr/bin/env bash
# Online race test: a host and JOINERS joiners (copies of the game on this
# computer) race each other on autopilot; then the results are compared.
#   TRACK=backyard_canyon AI=2 LAPS=1 JOINERS=1 tools/tests/net_race_test.sh
#   FORCE_ITEM=dart,balloon,...  every item box gives one of these
#   LEAVER=1 (LEAVE_AT=15)  the last joiner quits mid-race
#   AGAIN=1                 the host picks "Race again" once
#   JOIN_PACE=0.6          the joiners drive slower (the host spectates them)
# Exit 0 when every copy finished, they agree on every car's finish time and
# place, the other cars moved smoothly, and no script errors were logged.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
JOINERS=${JOINERS:-1}
export TRACK=${TRACK:-backyard_canyon} AI=${AI:-2} LAPS=${LAPS:-1} MAX=${MAX:-420}
export PLAYERS=$((JOINERS + 1))
DRIVERS=(samantha noah amelia chase)
NET=host DRIVER=${DRIVERS[0]} OUT=$OUTDIR/host.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_race_test.gd > $OUTDIR/host.log 2>&1 &
PIDS=($!)
sleep 4
for i in $(seq 1 $JOINERS); do
  LA=""
  if [ "${LEAVER:-0}" = "1" ] && [ $i = $JOINERS ]; then LA=${LEAVE_AT:-15}; fi
  # JOIN_PACE (e.g. 0.6): the joiners' cars slower, so the host finishes
  # first and watches them (spectating, Oct 18).
  PACE=${JOIN_PACE:-} LEAVE_AT=$LA NET=join DRIVER=${DRIVERS[$i]} OUT=$OUTDIR/join$i.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_race_test.gd > $OUTDIR/join$i.log 2>&1 &
  PIDS+=($!)
  sleep 1
done
for p in "${PIDS[@]}"; do wait $p; done
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|SCRIPT ERROR\|ERROR:\|at: " $f | grep -v "NET RESULT\|resources still in use" | head -20 | sed "s|^|$(basename $f .log): |"
done
python3 - "$OUTDIR" "$JOINERS" <<'EOF'
import json, sys, os, glob
d, n = sys.argv[1], int(sys.argv[2])
bad = 0
for f in glob.glob(os.path.join(d, "*.log")):
    errs = [l for l in open(f, errors="replace") if "SCRIPT ERROR" in l]
    if errs:
        print("%s: %d script errors" % (os.path.basename(f), len(errs)))
        bad += 1
try:
    sides = [json.load(open(os.path.join(d, "host.json")))] + [json.load(open(os.path.join(d, "join%d.json" % i))) for i in range(1, n + 1)]
except Exception as e:
    print("NET_RACE_TEST FAIL: missing results", e); sys.exit(1)
left = [s for s in sides if s.get("left")]
sides = [s for s in sides if not s.get("left")]
for s in left:
    print("%s left mid-race (races %s)" % (s["role"], s.get("races")))
for s in sides:
    if s.get("races", 1) < (2 if os.environ.get("AGAIN") == "1" else 1):
        print("%s only finished %s race(s)" % (s["role"], s.get("races")))
        bad += 1
for s in sides:
    print("%s: ok=%s snaps_in=%s events=%s ping=%s hits=%s items=%s bumps=%s" % (s["role"], s["ok"], s.get("snaps_in"), s.get("events_in"), s.get("ping_ms"), s["hits_taken"], s["items_used"], s["bumps"]))
    if not s["ok"]:
        bad += 1
h = sides[0]
for k, a in enumerate(h.get("cars", [])):
    line = "  car %d %-10s" % (a["id"], a["name"])
    for s in sides:
        b = s["cars"][k]
        line += "  | %s: %d %.3f %d/%d" % (s["role"][0], b["place"], b["finish"], b["hops"], b["frames"])
        if b["place"] != a["place"] or abs(b["finish"] - a["finish"]) > 0.02:
            line += " <-- DIFFERENT"
            bad += 1
        if b["frames"] > 0 and b["hops"] > b["frames"] * 0.02:
            line += " <-- JERKY"
            bad += 1
    print(line)
print("NET_RACE_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
