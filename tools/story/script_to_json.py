#!/usr/bin/env python3
"""The story session's script into the game's story data (Oct 31, 2026).

  python3 -I tools/story/script_to_json.py [design/story/orc-story-script.md]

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
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "design", "story", "orc-story-script.md")
OUT = os.path.join(ROOT, "assets", "story", "racing_story.json")
MOODS = {"normal", "happy", "talking", "smug", "worried", "angry", "laughing", "hit", "defeat"}

scenes = {}
cur = None
in_lines = False
for raw in open(SRC, encoding="utf-8"):
    line = raw.rstrip("\n")
    m = re.match(r"^### (r_\w+):\s*(.+)$", line)
    if m:
        cur = {"title": m.group(2).strip(), "status": "draft", "lines": []}
        scenes[m.group(1)] = cur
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
    if not v["lines"]:
        print("note: %s has no lines" % k)
json.dump({"source": "claude/orc-story-script.md", "scenes": scenes}, open(OUT, "w"), indent=1, ensure_ascii=False)
print("%d scenes, %d lines -> %s" % (len(scenes), sum(len(v["lines"]) for v in scenes.values()), os.path.relpath(OUT, ROOT)))
print("approved:", sum(v["status"] == "approved" for v in scenes.values()))
