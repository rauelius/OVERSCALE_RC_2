#!/bin/bash
# usage: run.sh scenario [shotdir]
G=/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/Godot_v4.7.2-stable_linux.x86_64
cd /home/claude/pocket-racing
if [ -n "$2" ]; then
  timeout 300 xvfb-run -a -s "-screen 0 1600x900x24" $G --path . --rendering-method gl_compatibility --fixed-fps 60 --script res://tools/tests/station_test.gd -- "$1" "$2" 2>&1
else
  timeout 120 $G --headless --path . --fixed-fps 60 --script res://tools/tests/station_test.gd -- "$1" 2>&1
fi | grep -v 'leaked\|RID alloc\|in use at exit\|PagedAllocator\|   at: \|instance dependency\|ALSA\|audio driver\|V-Sync\|OpenGL API\|status < 0\|^Godot Engine'
