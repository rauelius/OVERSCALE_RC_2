#!/usr/bin/env python3
"""The story session's script into the game's story data (Oct 31, 2026).

  python3 -I tools/story/script_to_json.py                   (Racing)
  python3 -I tools/story/script_to_json.py battlesville      (BattlesVille, Oct 31)
  python3 -I tools/story/script_to_json.py wheelball         (Wheel-Ball, Nov 1)
A scene that reuses another's still ("### wb_neo_canada (after): ...") gets
the id "<id>_after" and "still": "<id>". The same for "(won)" and "(lost)"
(Nov 3): the scene after winning or losing that boss race or match, on the
same picture ("### r_boss_samantha_02 (lost): ..." -> r_boss_samantha_02_lost).

Reads the project doc `claude/orc-story-script.md` (a copy is kept in
design/story/) and writes assets/story/racing_story.json: every Racing scene
("### r_<id>: <title>"), its status and its lines ("- SPEAKER (mood): text").
To change a line: change the script (or the copy), run this again.
"""
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
# Which story: Racing ("r_" scenes) or BattlesVille ("bv_" scenes).
KINDS = {
    "racing": ("r", "orc-story-script.md", "racing_story.json"),
    "battlesville": ("bv", "orc-story-script-battlesville.md", "battlesville_story.json"),
    "wheelball": ("wb", "orc-story-script.md", "wheelball_story.json"),
}
KIND = sys.argv[1] if len(sys.argv) > 1 else "racing"
PREFIX, DOC, JSON_NAME = KINDS[KIND]
SRC = os.path.join(ROOT, "design", "story", DOC)
OUT = os.path.join(ROOT, "assets", "story", JSON_NAME)
MOODS = {"normal", "happy", "talking", "smug", "worried", "angry", "laughing", "hit", "defeat"}

scenes = {}
cur = None
in_lines = False
for raw in open(SRC, encoding="utf-8"):
    line = raw.rstrip("\n")
    m = re.match(r"^### (" + PREFIX + r"_\w+)(?: \((after|won|lost)\))?:\s*(.+)$", line)
    if not m and KIND == "racing":
        # (Nov 24) The pre-cup comic vignettes ("### pc_<set>_<n>: ...") are
        # Racing scenes too; "### Set: ..." headings between them aren't scenes.
        m = re.match(r"^### (pc_\w+)(?: \((after|won|lost)\))?:\s*(.+)$", line)
    if not m and KIND == "battlesville":
        # (Nov 24) The BattlesVille group vignettes ("### bvg_<set>_<n>: ...").
        m = re.match(r"^### (bvg_\w+)(?: \((after|won|lost)\))?:\s*(.+)$", line)
    if m:
        cur = {"title": m.group(3).strip(), "status": "draft", "lines": []}
        if m.group(2):
            cur["still"] = m.group(1)
        scenes[m.group(1) + ("_" + m.group(2) if m.group(2) else "")] = cur
        in_lines = False
        continue
    if line.startswith("## ") or (line.startswith("### ") and not m):
        cur = None
        continue
    if cur is None:
        continue
    s = re.match(r"^- \*\*Status:\*\*\s*(.+)$", line)
    if s:
        cur["status"] = "approved" if "approved" in s.group(1) else "draft"
        continue
    if line.startswith("- **Lines:**"):
        in_lines = True
        continue
    if line.startswith("- **"):
        in_lines = False
        continue
    t = re.match(r"^\s+- ([A-Z][A-Z .'\-]*?) \((\w+)\):\s*(.+)$", line)
    if in_lines and t:
        mood = t.group(2).lower()
        if mood not in MOODS:
            print("note: %s has mood %r (using normal)" % (t.group(1), mood))
            mood = "normal"
        cur["lines"].append([t.group(1).strip(), mood, t.group(3).strip()])

for k, v in scenes.items():
    if not v["lines"] and k != "bv_shen_final":
        print("note: %s has no lines" % k)
json.dump({"source": "claude/" + DOC, "scenes": scenes}, open(OUT, "w"), indent=1, ensure_ascii=False)
print("%d scenes, %d lines -> %s" % (len(scenes), sum(len(v["lines"]) for v in scenes.values()), os.path.relpath(OUT, ROOT)))
print("approved:", sum(v["status"] == "approved" for v in scenes.values()))
