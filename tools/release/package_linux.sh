#!/usr/bin/env bash
# The Linux build as a .tar.gz (Rauel, Nov 14: "let's do the .tar.gz archive
# for the linux version"). A file downloaded on its own loses its "this is a
# program" permission on Linux, so the player would need a terminal to start
# it. A .tar.gz keeps the permission: extract, then double-click.
#
#   tools/release/package_linux.sh ea   [folder for the archive]   -> OverscaleRC2_Linux.tar.gz
#   tools/release/package_linux.sh demo [folder for the archive]   -> OverscaleRC2_Demo_Linux.tar.gz
#
# Run from anywhere; GODOT names the Godot 4.7.2 binary (default: godot).
# The Demo is exported as the project stands: for the smaller Demo, run
# tools/release/demo_trim.py --write and re-import first, as the Windows
# workflow does.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot="${GODOT:-godot}"
case "${1:-}" in
  ea)   preset="Linux Early Access"; dir="build/linux";      name="OverscaleRC2_Linux";      folder="OverscaleRC2" ;;
  demo) preset="Linux Demo";         dir="build/linux_demo"; name="OverscaleRC2_Demo_Linux"; folder="OverscaleRC2_Demo" ;;
  *) echo "usage: $0 ea|demo [folder for the archive]"; exit 2 ;;
esac
out="${2:-$root/build}"
mkdir -p "$root/$dir" "$out"
rm -f "$root/$dir/OverscaleRC2.x86_64"
"$godot" --headless --path "$root" --export-release "$preset" "$root/$dir/OverscaleRC2.x86_64" > "$root/$dir/export.log" 2>&1 || true
[ -s "$root/$dir/OverscaleRC2.x86_64" ] || { echo "The export failed: see $dir/export.log"; exit 1; }
cat > "$root/$dir/README.txt" <<'TXT'
Overscale RC 2 (Linux)

To play: double-click OverscaleRC2.x86_64.
If your file manager asks whether to run it, choose Run (or Execute).

The game uses Vulkan, and OpenGL if Vulkan cannot start.
TXT
chmod 755 "$root/$dir/OverscaleRC2.x86_64"; chmod 644 "$root/$dir/README.txt"
# (Nov 24) The tuning numbers in plain words, next to the game.
cp "$root/tuning.cfg" "$root/$dir/tuning.cfg"; chmod 644 "$root/$dir/tuning.cfg"
# (Dec 8, Rauel) The graphics bench: double-click next to the game (EA only).
if [ "$1" = "ea" ]; then cp "$root/tools/release/bench.sh" "$root/$dir/bench.sh"; chmod 755 "$root/$dir/bench.sh"; fi
# (gzip -1: the game's data is already packed, so a slower setting saves nothing.)
tar --owner=0 --group=0 --numeric-owner -C "$root/$dir" --transform "s,^,$folder/," -cf - OverscaleRC2.x86_64 README.txt tuning.cfg $([ "$1" = "ea" ] && echo bench.sh) | gzip -1 > "$out/$name.tar.gz"
ls -la "$out/$name.tar.gz"
sha256sum "$out/$name.tar.gz"
