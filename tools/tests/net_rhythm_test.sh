#!/usr/bin/env bash
# Online Music Battle (Nov 9): a host and joiners (copies of the game on this
# computer) play one song, ended early at CUT seconds.
#   tools/tests/net_rhythm_test.sh
#   JOINERS=2 CPUS=1 tools/tests/net_rhythm_test.sh
# Exit 0 when every copy showed results, the songs started together, every
# copy shows the same results, joiner 1's attack reached the host (on the
# host's own highway and on the other copies), and no script errors.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
export MAX=${MAX:-150} CPUS=${CPUS:-1} CUT=${CUT:-30}
JOINERS=${JOINERS:-1}
export PLAYERS=$((JOINERS + 1))
DRIVERS=(chase amelia samantha noah)
mkdir -p $OUTDIR/home0
# SHOT=1: the host's screen is drawn (xvfb), saved at SHOT_AT song seconds and at the results.
if [ -n "${SHOT:-}" ]; then
  HOST_RUN="xvfb-run -a -s \"-screen 0 1600x900x24\" $GODOT --path . --rendering-method gl_compatibility --resolution 1600x900"
  export SHOT_FILE=$OUTDIR/host_view.png
else
  HOST_RUN="$GODOT --headless --path ."
fi
HOME=$OUTDIR/home0 NET=host SHOT=${SHOT_FILE:-} DRIVER=${DRIVERS[0]} OUT=$OUTDIR/host.json timeout $((MAX + 60)) bash -c "$HOST_RUN -s res://tools/tests/net_rhythm_test.gd" > $OUTDIR/host.log 2>&1 &
PIDS=($!)
sleep 4
for i in $(seq 1 $JOINERS); do
  mkdir -p $OUTDIR/home$i
  HOME=$OUTDIR/home$i IDX=$i NET=join SHOT= DRIVER=${DRIVERS[$i]} OUT=$OUTDIR/join$i.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_rhythm_test.gd > $OUTDIR/join$i.log 2>&1 &
  PIDS+=($!)
  sleep 1
done
for p in "${PIDS[@]}"; do wait $p; done
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|SCRIPT ERROR\|ERROR:" $f | grep -v "NET RESULT\|resources still in use" | head -10 | sed "s|^|$(basename $f .log): |"
done
python3 - "$OUTDIR" "$JOINERS" "$CPUS" "${SHOT:-}" <<'EOF'
import json, sys, os
d, n, cpus = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
# (A picture run draws the host's screen in software, a few frames a second:
# its start isn't timed.)
shot = sys.argv[4] != ""
bad = 0
for f in ["host.log"] + ["join%d.log" % i for i in range(1, n + 1)]:
    errs = [l for l in open(os.path.join(d, f), errors="replace") if "SCRIPT ERROR" in l]
    if errs:
        print("%s: %d script errors" % (f, len(errs))); bad += 1
try:
    h = json.load(open(os.path.join(d, "host.json")))
    js = [json.load(open(os.path.join(d, "join%d.json" % i))) for i in range(1, n + 1)]
except Exception as e:
    print("NET_RHYTHM_TEST FAIL: missing results", e); sys.exit(1)
seats = n + 1 + cpus
for s in [h] + js:
    print("%s%s: ok=%s song zero %.3f, %d panels, snaps_in=%s events=%s" % (s["role"], s.get("idx", ""), s["ok"], s.get("song_zero", -1), s.get("panels", -1), s.get("snaps_in"), s.get("events_in")))
    print("   results: %s" % s.get("results"))
    print("   attack: %s" % s.get("p3"))
    if not s["ok"]:
        bad += 1
    if s.get("panels") != seats - 1:
        print("<-- should show %d panels (everyone else)" % (seats - 1)); bad += 1
    if len(s.get("results", [])) != seats:
        print("<-- %d seats expected" % seats); bad += 1
for s in js:
    if not shot and abs(h.get("song_zero", -9) - s.get("song_zero", 9)) > 0.1:
        print("<-- the songs started apart (%.3f s)" % abs(h.get("song_zero", -9) - s.get("song_zero", 9))); bad += 1
    a = sorted((r[0], r[1], r[2]) for r in h.get("results", []))
    b = sorted((r[0], r[1], r[2]) for r in s.get("results", []))
    if a != b:
        print("<-- %s%s's results differ from the host's" % (s["role"], s.get("idx", ""))); bad += 1
    if not any(r[2] > 0 for r in s.get("results", [])):
        print("<-- nobody scored"); bad += 1
j1 = js[0]
if "attacked" not in j1.get("p3", {}):
    print("<-- joiner 1 never attacked the host"); bad += 1
elif not h.get("p3", {}).get("host_saw_own_attack"):
    print("<-- the attack never reached the host's highway"); bad += 1
for s in js[1:]:
    if not s.get("p3", {}).get("saw_host_attacked"):
        print("<-- %s%s never saw the host under attack" % (s["role"], s.get("idx", ""))); bad += 1
print("NET_RHYTHM_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
