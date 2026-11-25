"""(Nov 25) Amelia & Jozi's tutorials -> assets/story/tutorials.json.

Lines (file, speaker, mood, text) come from design/story/tutorial_lines.tsv
(the recording scripts' lines.tsv files, as voiced). The steps (what the
player does, the on-screen text with the keys filled from the input map,
which lines and which reminder) follow claude/story-tutorials-script-nov25.md.
Run: python3 -I tools/story/tutorials_to_json.py
"""
import csv, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LINES = os.path.join(ROOT, "design", "story", "tutorial_lines.tsv")
OUT = os.path.join(ROOT, "assets", "story", "tutorials.json")


def r(mode, a, b=None):
    return ["tut_%s_%02d" % (mode, n) for n in range(a, (b or a) + 1)]


def c(a, b=None):
    return ["tut_wheelball_catch_%02d" % n for n in range(a, (b or a) + 1)]


# (id, on screen, lines, reminder)
MODES = {
    "racing": {
        "intro": r("racing", 1, 4),
        "steps": [
            ("drive", "RT (W) Gas · LT (S) Brake", r("racing", 5, 6), r("racing", 7)),
            ("drift", "LB / RB (Shift) Drift", r("racing", 8, 9), r("racing", 10)),
            ("boost", "X (E) Boost", r("racing", 11, 12), r("racing", 13)),
            ("pad", "Drive over the glowing strip", r("racing", 14, 15), r("racing", 16)),
            ("combs", "Each honeycomb: 1/4 meter", r("racing", 17, 19), r("racing", 20)),
            ("hover", "A (Space) Jump · again in the air: Hover", r("racing", 21, 24), r("racing", 25)),
            ("trick", "Y (G) in the air: Trick (the stick picks it)", r("racing", 26, 27), r("racing", 28)),
            ("slam", "Tap LB / RB (Shift) in the air: Slam", r("racing", 29, 30), r("racing", 31)),
            ("espresso", "B (F) Use item", r("racing", 32, 34), r("racing", 35)),
            ("dart", "B (F) Use item · stick forward: throw ahead · stick back: fire backward", r("racing", 36, 37), r("racing", 38)),
            # The final lap: 39-40 react to the dart, 41-42 on the grid, 43 after GO.
            ("final", "Finish 1st", r("racing", 39, 43), r("racing", 44)),
        ],
        "goodbye": r("racing", 45, 48),
    },
    "battle": {
        "intro": r("battle", 1, 5),
        "steps": [
            ("drive", "Stick: Gas / Brake", r("battle", 6, 7), r("battle", 8)),
            ("turbo", "X (E) Turbo", r("battle", 9, 10), r("battle", 11)),
            ("hop", "A (Space) Hop", r("battle", 12), r("battle", 13)),
            ("drift", "LB (Shift) Drift", r("battle", 14, 15), r("battle", 16)),
            ("gun", "RB (H) Gun", r("battle", 17, 18), r("battle", 19)),
            ("trick", "Y (G) in the air: Trick", r("battle", 20, 21), r("battle", 22)),
            ("weapon", "B (F) Weapon · D-pad (B / N): switch weapons", r("battle", 23, 24), r("battle", 25)),
            ("pickup", "Pickups: health, turbo, weapon, special · Back (R): back on your wheels", r("battle", 26, 29), r("battle", 30)),
            ("special", "Y (G) on the ground: Special", r("battle", 31, 32), r("battle", 33)),
            ("final", "Trick for weapons · Wreck 2 dummies", r("battle", 34, 35), r("battle", 36)),
        ],
        "goodbye": r("battle", 37, 40),
    },
    "basher": {
        "intro": r("basher", 1, 5),
        "steps": [
            ("flip", "A (Space) Jump · stick in the air: Flip / Spin", r("basher", 6, 7), r("basher", 8)),
            ("grind", "Y (G) Grind", r("basher", 9), r("basher", 10)),
            ("transfer", "Y (G) again on a rail: Transfer", r("basher", 11, 12), r("basher", 13)),
            ("manual", "Stick back on the ground: Manual", r("basher", 14, 15), r("basher", 16)),
            ("wall", "Drive up the wall · A (Space): Wall jump", r("basher", 17, 18), r("basher", 19)),
            ("hover", "A (Space) twice, hold the second: Hover (uses boost)", r("basher", 20, 21), r("basher", 22)),
            ("fly", "X (E) in the air: Boost-fly", r("basher", 23, 24), r("basher", 25)),
            ("slam", "LB (Shift) in the air · Tap: Slam bounce · Hold: Slam drift", r("basher", 26, 27), r("basher", 28)),
            ("roll", "RB (V) + stick: Roll", r("basher", 29, 30), r("basher", 31)),
            ("special", "D-pad: two quick taps, then B (F) in the air or Y (G) on a rail", r("basher", 32, 33), r("basher", 34)),
            ("combo", "Link 3 tricks · Land and roll away to bank", r("basher", 35, 36), r("basher", 37)),
        ],
        "goodbye": r("basher", 38, 41),
    },
    "wheelball": {
        "intro": r("wheelball", 1, 4),
        "steps": [
            ("touch", "RT (W) Gas · LT (S) Brake", r("wheelball", 5, 6), r("wheelball", 7)),
            ("cam", "SELECT (R) Ball cam", r("wheelball", 8), r("wheelball", 9)),
            ("boost", "X (E) Boost", r("wheelball", 10, 11), r("wheelball", 12)),
            ("jumphit", "A (Space) Jump", r("wheelball", 13, 14), r("wheelball", 15)),
            ("dodge", "A (Space) again + stick: Dodge", r("wheelball", 16, 17), r("wheelball", 18)),
            ("slide", "LB (Shift) Powerslide", r("wheelball", 19, 20), r("wheelball", 21)),
            ("trick", "Y (G) in the air: Trick", r("wheelball", 22, 23), r("wheelball", 24)),
            ("fill", "Y (G) in the air: Trick · fills the orange catch meter", c(1, 2), c(3)),
            ("catch", "Full meter: drive to the ball to catch it · Drift circles at full boost fill it too · stop and it ALL drains", c(4, 7), c(8)),
            ("release", "LB (Shift): Let go (pass / shoot)", c(9, 10), c(11)),
            ("goal", "Score!", r("wheelball", 25, 26), r("wheelball", 27)),
            ("goalie", "Score past the goalie", r("wheelball", 28, 29), r("wheelball", 30)),
        ],
        "goodbye": r("wheelball", 31, 36),
    },
}


def main():
    lines = {}
    with open(LINES, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f, delimiter="\t"):
            stem = row["file"].rsplit(".", 1)[0]
            lines[stem] = [row["speaker"], row["mood"], row["line"], stem]
    used = set()

    def take(stems):
        out = []
        for s in stems:
            if s not in lines:
                raise SystemExit("missing line " + s)
            if s in used:
                raise SystemExit("used twice " + s)
            used.add(s)
            out.append(lines[s])
        return out

    data = {}
    for mode, m in MODES.items():
        data[mode] = {
            "intro": take(m["intro"]),
            "steps": [{"id": sid, "screen": scr, "lines": take(ls), "reminder": take(rm)} for sid, scr, ls, rm in m["steps"]],
            "goodbye": take(m["goodbye"]),
        }
    left = set(lines) - used
    if left:
        raise SystemExit("unused lines: %s" % sorted(left))
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    print("tutorials.json: %d lines, %s" % (len(used), {k: len(v["steps"]) for k, v in data.items()}))


main()
