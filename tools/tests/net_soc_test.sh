#!/usr/bin/env bash
# Wheel-Ball online (Nov 8): a host and joiners (copies of the game on this
# computer). Part 1: a 1v1. Part 2: teams, with computer players filling them.
#   ARENA=trinity_stadium tools/tests/net_soc_test.sh
#   SIZE=3 JOINERS=2 TEAMS=0,0,1 tools/tests/net_soc_test.sh   (each copy's team, host first)
# Exit 0 when both reach the end, agree on the score and the goals, started
# together, the other's car was a smooth puppet (no AI), the joiner's ball
# followed the host's, the joiner's car touched the host's ball, and no
# script errors.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
export ARENA=${ARENA:-trinity_stadium} MAX=${MAX:-150} SIZE=${SIZE:-1}
JOINERS=${JOINERS:-1}
export PLAYERS=$((JOINERS + 1))
IFS=, read -r -a TEAM_OF <<< "${TEAMS:-}"
DRIVERS=(chase amelia samantha noah tyrone tabitha)
mkdir -p $OUTDIR/home0
HOME=$OUTDIR/home0 NET=host TEAM=${TEAM_OF[0]:-} DRIVER=${DRIVERS[0]} OUT=$OUTDIR/host.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_soc_test.gd > $OUTDIR/host.log 2>&1 &
PIDS=($!)
sleep 4
for i in $(seq 1 $JOINERS); do
  mkdir -p $OUTDIR/home$i
  HOME=$OUTDIR/home$i IDX=$i NET=join TEAM=${TEAM_OF[$i]:-} DRIVER=${DRIVERS[$i]} OUT=$OUTDIR/join$i.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_soc_test.gd > $OUTDIR/join$i.log 2>&1 &
  PIDS+=($!)
  sleep 1
done
for p in "${PIDS[@]}"; do wait $p; done
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|SCRIPT ERROR\|ERROR:\|at: " $f | grep -v "NET RESULT\|resources still in use" | head -12 | sed "s|^|$(basename $f .log): |"
done
python3 - "$OUTDIR" "$JOINERS" "$SIZE" <<'EOF'
import json, sys, os, bisect
d, n, size = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
bad = 0
for f in ["host.log"] + ["join%d.log" % i for i in range(1, n + 1)]:
    errs = [l for l in open(os.path.join(d, f), errors="replace") if "SCRIPT ERROR" in l]
    if errs:
        print("%s: %d script errors" % (f, len(errs))); bad += 1
try:
    h = json.load(open(os.path.join(d, "host.json")))
    js = [json.load(open(os.path.join(d, "join%d.json" % i))) for i in range(1, n + 1)]
except Exception as e:
    print("NET_SOC_TEST FAIL: missing results", e); sys.exit(1)
j = js[0]
for s in [h] + js:
    print("%s: late kickoff %.2f s; ok=%s go=%.2f score=%s goals=%s snaps_in=%s ball_snaps=%s events=%s" % (s["role"], s.get("kickoff_late", -9), s["ok"], s.get("go", -1), s.get("score"), s.get("goals"), s.get("snaps_in"), s.get("ball_snaps_in"), s.get("events_in")))
    if not s["ok"]:
        bad += 1
    for pid, p in s.get("puppets", {}).items():
        line = "   puppet %s: %d hops in %d frames, ai=%s" % (pid, p["hops"], p["frames"], p["ai"])
        if p["ai"]:
            line += " <-- HAS AI"; bad += 1
        if p["frames"] < 200 or p["hops"] > p["frames"] * 0.02:
            line += " <-- JERKY OR STILL"; bad += 1
        print(line)
for s in js:
    if h.get("score") != s.get("score") or h.get("goals") != s.get("goals"):
        print("<-- the score or the goals differ"); bad += 1
    if abs(h.get("go", -9) - s.get("go", 9)) > 0.1:
        print("<-- started apart"); bad += 1
# (Part 2) The same line-up everywhere: each team full; the host drives the
# computer players, the joiners show them as puppets; one "me" each.
lu = h.get("lineup", [])
print("line-up (host): %s" % lu)
if [x[1] for x in lu].count(0) != size or [x[1] for x in lu].count(1) != size:
    print("<-- each team should have %d cars" % size); bad += 1
for s in js:
    other = s.get("lineup", [])
    if [x[:2] for x in other] != [x[:2] for x in lu]:
        print("<-- %s's line-up differs: %s" % (s["role"], other)); bad += 1
    for a, b in zip(lu, other):
        if a[2] == "ai" and b[2] != "puppet":
            print("<-- a computer player isn't a puppet on a joiner: %s" % b); bad += 1
for s in [h] + js:
    if [x[2] for x in s.get("lineup", [])].count("me") != 1:
        print("<-- %s doesn't drive exactly one car" % s["role"]); bad += 1
for s in [h] + js:
    kb = s.get("kick_bad", [])
    print("%s: %d kickoffs checked, %d cars off their spot%s (victory-roll frames %d)" % (s["role"], s.get("kick_checks", 0), len(kb), (": %s" % kb[:6]) if kb else "", s.get("rolls", 0)))
    if kb:
        print("<-- cars not in the kickoff formation"); bad += 1
if (h.get("score") or [0, 0])[0] < 2:
    print("<-- Blue should have the host's two shots"); bad += 1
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
# (Part 3, Nov 9) Contact between the host and the first joiner.
hp, jp = h.get("p3", {}), j.get("p3", {})
print("contact (host): %s fumbles=%s tackles=%s" % (hp, h.get("fumbles"), h.get("tackles")))
print("contact (joiner 1): %s fumbles=%s tackles=%s" % (jp, j.get("fumbles"), j.get("tackles")))
for ok, what in [(hp.get("gave_joiner") and jp.get("carried"), "the joiner's car didn't carry the host's ball"),
                 (jp.get("let_go") and hp.get("joiner_flung"), "the joiner's pass didn't reach the host's ball"),
                 (hp.get("host_fumbled") and jp.get("fumble_seen", 0) >= 1, "the joiner's tackle didn't knock the ball off the host's car"),
                 (jp.get("demo", 0) >= 1 and hp.get("host_tackled") and jp.get("saw_host_tackled"), "the joiner's supersonic hit didn't tackle the host's car on both screens")]:
    if not ok and size == 1:
        print("<-- " + what); bad += 1
    elif not ok:
        print("(not checked with computer players on the field, who tackle too: %s)" % what)
print("NET_SOC_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
