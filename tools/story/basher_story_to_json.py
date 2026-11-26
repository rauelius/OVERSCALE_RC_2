#!/usr/bin/env python3
"""(Nov 25, 2026) The Basher Park Story's lines, from the story session's
recording list (lines.tsv: file, speaker, mood, line) into
assets/story/basher_story.json: {"moments": {moment: [[speaker, mood, line,
voice id], ...]}}, a moment being the file name without its _NN (for
example "high_school_m1_before", "bpv_01", "bp_opening_02").

    python3 tools/story/basher_story_to_json.py "<path>/lines.tsv"
"""
import csv, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
moments = {}
with open(sys.argv[1], encoding="utf-8") as f:
    for row in csv.DictReader(f, delimiter="\t"):
        fid = row["file"].strip().removesuffix(".wav")   # story/bpv_01_03
        name = fid.split("/", 1)[1]
        m = re.match(r"(.+)_(\d\d)$", name)
        moments.setdefault(m.group(1), []).append([row["speaker"].strip(), row["mood"].strip(), row["line"].strip(), fid])
for k in moments:
    moments[k].sort(key=lambda r: r[3])
out = os.path.join(ROOT, "assets", "story", "basher_story.json")
json.dump({"source": "Recording scripts/lines.tsv, ORC_Basher_Story_Full_Nov25.zip", "moments": moments}, open(out, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(len(moments), "moments,", sum(len(v) for v in moments.values()), "lines ->", out)
