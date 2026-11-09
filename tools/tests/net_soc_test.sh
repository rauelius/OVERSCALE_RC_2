#!/usr/bin/env bash
# Wheel-Ball online, part 1 (Nov 8): a host and a joiner (copies of the game
# on this computer) play a 1v1.
#   ARENA=trinity_stadium tools/tests/net_soc_test.sh
# Exit 0 when both reach the end, agree on the score and the goals, started
# together, the other's car was a smooth puppet (no AI), the joiner's ball
# followed the host's, the joiner's car touched the host's ball, and no
# script errors.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
export ARENA=${ARENA:-trinity_stadium} MAX=${MAX:-150}
mkdir -p $OUTDIR/home0 $OUTDIR/home1
HOME=$OUTDIR/home0 NET=host OUT=$OUTDIR/host.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_soc_test.gd > $OUTDIR/host.log 2>&1 &
H=$!
sleep 4
HOME=$OUTDIR/home1 NET=join OUT=$OUTDIR/join.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_soc_test.gd > $OUTDIR/join.log 2>&1 &
J=$!
wait $H; wait $J
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|SCRIPT ERROR\|ERROR:\|at: " $f | grep -v "NET RESULT\|resources still in use" | head -12 | sed "s|^|$(basename $f .log): |"
done
python3 - "$OUTDIR" <<'EOF'
import json, sys, os, bisect
d = sys.argv[1]
bad = 0
for f in ("host.log", "join.log"):
    errs = [l for l in open(os.path.join(d, f), errors="replace") if "SCRIPT ERROR" in l]
    if errs:
        print("%s: %d script errors" % (f, len(errs))); bad += 1
try:
    h = json.load(open(os.path.join(d, "host.json")))
    j = json.load(open(os.path.join(d, "join.json")))
except Exception as e:
    print("NET_SOC_TEST FAIL: missing results", e); sys.exit(1)
for s in (h, j):
    print("%s: ok=%s go=%.2f score=%s goals=%s snaps_in=%s ball_snaps=%s events=%s" % (s["role"], s["ok"], s.get("go", -1), s.get("score"), s.get("goals"), s.get("snaps_in"), s.get("ball_snaps_in"), s.get("events_in")))
    if not s["ok"]:
        bad += 1
    for pid, p in s.get("puppets", {}).items():
        line = "   puppet %s: %d hops in %d frames, ai=%s" % (pid, p["hops"], p["frames"], p["ai"])
        if p["ai"]:
            line += " <-- HAS AI"; bad += 1
        if p["frames"] < 200 or p["hops"] > p["frames"] * 0.02:
            line += " <-- JERKY OR STILL"; bad += 1
        print(line)
if h.get("score") != j.get("score") or h.get("goals") != j.get("goals"):
    print("<-- the score or the goals differ"); bad += 1
if (h.get("score") or [0, 0])[0] < 2:
    print("<-- Blue should have the host's two shots"); bad += 1
if abs(h.get("go", -9) - j.get("go", 9)) > 0.1:
    print("<-- started apart"); bad += 1
if j.get("ball_snaps_in", 0) < 200:
    print("<-- the joiner got too few ball snapshots"); bad += 1
if h.get("joiner_touches", 0) < 1:
    print("<-- the joiner's car never touched the host's ball"); bad += 1
else:
    print("joiner touches on the host: %d" % h["joiner_touches"])
# The joiner's ball vs the host's: the joiner shows the host's ball as it
# was BALL_DELAY ago (0.04 s), run forward to now.
hl = h.get("ball_log", [])
ht = [r[0] for r in hl]
errs = []
for r in j.get("ball_log", []):
    tt = r[0]
    k = bisect.bisect_left(ht, tt)
    if 0 < k < len(ht) and ht[k] - ht[k - 1] < 0.05:
        a, b = hl[k - 1], hl[k]
        f = (tt - a[0]) / max(b[0] - a[0], 1e-6)
        hp = [a[i] + (b[i] - a[i]) * f for i in (1, 2, 3)]
        e = sum((hp[i] - r[i + 1]) ** 2 for i in range(3)) ** 0.5
        if e < 20:   # (not a reset / kickoff jump)
            errs.append(e)
errs.sort()
if errs:
    med = errs[len(errs) // 2]; p95 = errs[int(len(errs) * 0.95)]
    print("joiner's ball vs host's at the same moment: median %.2f m, 95%% %.2f m (%d samples)" % (med, p95, len(errs)))
    if med > 1.5 or p95 > 4.0:
        print("<-- the joiner's ball is too far from the host's"); bad += 1
else:
    print("<-- no ball samples to compare"); bad += 1
print("NET_SOC_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
