#!/usr/bin/env bash
# Overscale RC 2 graphics bench (Early Access, Linux).
# Put this file next to OverscaleRC2.x86_64 and run it (double-click, "Run").
# The game opens at 1920x1080 and plays a fixed script for about 15 minutes
# (stills and a short 8-car race on each setting, a bot drives). It starts the
# game again for every step, so a step that closes the game only costs that
# step. Don't touch the mouse or keyboard; Esc stops the run. Results go to the
# Bench folder next to the game: open index.html in the newest folder.
# bench_console.txt next to the folders keeps the game's own messages, in case
# something goes wrong. If this is stopped in the middle, run it again and it
# carries on where it was.
cd "$(dirname "$0")" || exit 1
if [ ! -f ./OverscaleRC2.x86_64 ]; then
  echo "Put bench.sh in the same folder as OverscaleRC2.x86_64, then run it again."
  read -r -p "Press Enter to close. " _
  exit 1
fi
chmod +x ./OverscaleRC2.x86_64 2>/dev/null
mkdir -p Bench
echo "Overscale RC 2 bench: it takes about 15 minutes. Please leave the mouse and keyboard alone (Esc stops it)."
tries=0
while [ "$tries" -lt 60 ]; do
  tries=$((tries + 1))
  ./OverscaleRC2.x86_64 --verbose -- --bench-loop 2>&1 | tee -a Bench/bench_console.txt
  [ -f Bench/continue.flag ] || break
done
echo
echo "Bench finished. Open index.html in the newest folder inside Bench."
read -r -p "Press Enter to close. " _
