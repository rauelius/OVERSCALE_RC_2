#!/bin/sh
# Records Music Mode footage for every Battlesville arena (tools/rhythm/record_battle.gd).
cd "$(dirname "$0")/../.."
for a in rooftop missile_site washington_park trailer_park hartford powder_ridge daffodil heitmann; do
	ARENA=$a godot --headless --path . --fixed-fps 60 --script res://tools/rhythm/record_battle.gd 2>&1 | grep -E "record_battle|SCRIPT ERROR"
done
