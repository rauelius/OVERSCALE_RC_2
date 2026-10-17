#!/bin/sh
# Music Mode footage: records an AI race on every racing track (150 s each,
# about 75 s of work per track headless). Usage from the project folder:
#   sh tools/rhythm/record_all_laps.sh [godot binary] [track ...]
GODOT=${1:-godot}
shift 2>/dev/null
TRACKS=${*:-$(ls scenes/tracks/*.tscn | xargs -n1 basename | sed 's/\.tscn$//')}
for t in $TRACKS; do
	TRACK=$t timeout 900 "$GODOT" --headless --path . --fixed-fps 60 --script res://tools/rhythm/record_laps.gd 2>&1 | grep -E "^record_laps|SCRIPT ERROR|race never started"
done
