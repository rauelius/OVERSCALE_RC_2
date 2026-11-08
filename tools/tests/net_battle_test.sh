#!/usr/bin/env bash
# Online BattlesVille test (Nov 7, part 1): a host and JOINERS joiners
# (copies of the game on this computer) in one match, every car on its AI.
#   ARENA=rooftop BOTS=2 JOINERS=1 tools/tests/net_battle_test.sh
# Exit 0 when every copy saw the match end, they agree on the winner and on
# every car's lives, the other cars moved smoothly, and no script errors.
set -u
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-~/bin/godot}
OUTDIR=${OUTDIR:-$(mktemp -d)}
JOINERS=${JOINERS:-1}
export ARENA=${ARENA:-rooftop} BOTS=${BOTS:-2} MAX=${MAX:-200} FIGHT=${FIGHT:-0} SPECIALS=${SPECIALS:-0}
export PLAYERS=$((JOINERS + 1))
DRIVERS=(samantha noah amelia chase)
mkdir -p $OUTDIR/home0
HOME=$OUTDIR/home0 NET=host DRIVER=${DRIVERS[0]} OUT=$OUTDIR/host.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_battle_test.gd > $OUTDIR/host.log 2>&1 &
PIDS=($!)
sleep 4
for i in $(seq 1 $JOINERS); do
  mkdir -p $OUTDIR/home$i
  HOME=$OUTDIR/home$i JOIN_NO=$i NET=join DRIVER=${DRIVERS[$i]} OUT=$OUTDIR/join$i.json timeout $((MAX + 60)) $GODOT --headless --path . -s res://tools/tests/net_battle_test.gd > $OUTDIR/join$i.log 2>&1 &
  PIDS+=($!)
  sleep 1
done
for p in "${PIDS[@]}"; do wait $p; done
echo "logs in $OUTDIR"
for f in $OUTDIR/*.log; do
  grep -h "NET \|NetBattle\|SCRIPT ERROR\|ERROR:\|at: " $f | grep -v "NET RESULT\|resources still in use" | head -20 | sed "s|^|$(basename $f .log): |"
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
    print("NET_BATTLE_TEST FAIL: missing results", e); sys.exit(1)
for s in sides:
    print("%s: ok=%s result=%s winner=%s snaps_in=%s events=%s wrecks_sent=%s" % (s["role"], s["ok"], s.get("result"), s.get("winner"), s.get("snaps_in"), s.get("events_in"), s.get("wrecks_sent")))
    if not s["ok"]:
        bad += 1
h = sides[0]
fight = os.environ.get("FIGHT") == "1"
if not fight and (h.get("winner") != 0 or h.get("result") != "win"):
    print("the host's car should have won"); bad += 1
for s in sides:
    if s.get("winner") != h.get("winner"):
        print("%s: a different winner" % s["role"]); bad += 1
    want = "win" if s.get("winner") == s.get("me") else "lose"
    if s.get("winner", -1) >= 0 and s.get("result") != want:
        print("%s: result %s, should be %s" % (s["role"], s.get("result"), want)); bad += 1
if os.environ.get("SPECIALS") == "1":
    # Every special one copy fired went off on every other copy, and some
    # specials hurt or stunned cars across computers.
    out = sum(s.get("specials_out", 0) for s in sides)
    for s in sides:
        elsewhere = out - s.get("specials_out", 0)
        got = s.get("specials_in", 0) + s.get("specials_skipped", 0)
        print("%s: %d specials came in (%d skipped: wrecked here), %d fired elsewhere" % (s["role"], s.get("specials_in", 0), s.get("specials_skipped", 0), elsewhere))
        if got != elsewhere or s.get("specials_skipped", 0) > 2:
            bad += 1
    fired = sorted(set(x for s in sides for x in s.get("specials_sent", [])))
    print("specials fired (%d): %s" % (len(fired), ", ".join(fired)))
    hurt = {}
    for s in sides:
        for k, v in s.get("hurt_by_others", {}).items():
            hurt[k] = hurt.get(k, 0) + v
        print("%s: hurt by others %s, stuns taken %s, others' cars seen %s" % (s["role"], s.get("hurt_by_others"), s.get("stuns_taken"), s.get("puppet_status")))
    if not any(s.get("puppet_status") for s in sides):
        print("no status (giant, invincible, stunned...) showed on another computer's car"); bad += 1
    if len(fired) < 21:
        print("not every special was fired"); bad += 1
    if not hurt:
        print("no special hurt a car across computers"); bad += 1
# (Part 3b) Crates: the same count taken on every copy; the timed hazards
# changed state at the same moments (host time) on every copy.
taken = [s.get("pickups_taken", 0) for s in sides]
print("crates: %s on the arena, taken %s" % (h.get("pickups"), taken))
if max(taken) - min(taken) > 1:
    print("the copies disagree on crates taken"); bad += 1
for path, hl in h.get("hazards", {}).items():
    for s in sides[1:]:
        jl = s.get("hazards", {}).get(path, [])
        # Compare the changes both saw (a copy may start or stop a little apart).
        hs = [x for x in hl if x[0] > 3.0]
        worst = 0.0
        matched = 0
        for t, st in hs:
            near = [abs(t - u) for u, st2 in jl if st2 == st and abs(t - u) < 2.0]
            if near:
                matched += 1
                worst = max(worst, min(near))
        name = path.split("/")[-1]
        print("hazard %-22s host %d changes, %s matched %d, worst %.2f s apart" % (name, len(hl), s["role"], matched, worst))
        if hs and (matched < len(hs) - 1 or worst > 0.3):
            print("   <-- OUT OF STEP"); bad += 1
if fight:
    # Hurt across computers: some car's damage, as its own computer counted
    # it, came from a car another computer drives.
    if sum(s.get("shots_in", 0) for s in sides) == 0:
        print("no shots crossed computers"); bad += 1
for k, a in enumerate(h.get("cars", [])):
    line = "  car %d %-10s" % (a["id"], a["name"])
    for s in sides:
        b = s["cars"][k]
        line += "  | %s: lives %d out %s kills %d dmg %.0f %d/%d" % (s["role"][0], b["lives"], b["out"], b["kills"], b.get("dealt", 0), b["hops"], b["frames"])
        if b["lives"] != a["lives"] or b["out"] != a["out"] or b["kills"] != a["kills"] or abs(b.get("dealt", 0) - a.get("dealt", 0)) > 1.0:
            line += " <-- DIFFERENT"
            bad += 1
        if b["frames"] > 0 and b["hops"] > b["frames"] * 0.02:
            line += " <-- JERKY"
            bad += 1
    print(line)
print("NET_BATTLE_TEST %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
sys.exit(0 if bad == 0 else 1)
EOF
