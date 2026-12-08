#!/bin/bash
# The Android Early Access APK, built in the cloud workspace (Nov 24, 2026,
# Rauel: "run well on 3GB-ish phones"; the PC builds aren't touched).
#
#   tools/release/android_build.sh <out folder> <keystore> <keystore password file> <version code>
#
# 1. Copies the game (no .git) to a separate build tree ($ANDROID_TREE,
#    default ../android_tree next to the repo), keeping .godot so unchanged
#    files don't re-import. Everything below happens in that copy only.
# 1b. (Nov 29) The 12 launch drivers' old models from deffeb8 (the HD ones
#    are PC only, Rauel: "for good").
# 2. Phone texture formats (ETC2/ASTC), the version code, a build stamp.
# 3. demo_trim.py --phone --limit 512: 3D textures capped at 512 px, JPG
#    pictures stored lossy, the music at 96 kbps (stereo).
# 3b. (Nov 26) The painted signs at 256 px, the museum's paintings at 512.
# 4. android_pictures.py: stills 1280x720, comic pages 1920x1080, level
#    backgrounds 1600 wide, other menu art 1280 wide.
# 5. glb_shrink.py 512: pictures packed inside models capped at 512 px.
#    (Voices stay as they are, about 45 kbps; sound effects stay WAV.)
# 6. Import, the smoke test (android_smoke_test.gd on the exported pack),
#    then the signed APK (apksigner from Ubuntu's packages, in a small
#    Android SDK folder of links).
# The signing key and its password are never in the repo (Rauel keeps them
# in G:\Claude-Code\OverscaleRC2_Keys\).
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
out="$1"; ks="$2"; ks_pass_file="$3"; code="$4"
tree="${ANDROID_TREE:-$repo/../android_tree}"
godot="${GODOT:-godot}"
# (Dec 1, Rauel) ANDROID_PRESET="Android Demo" builds the Android Demo the
# same way (its version code, the demo's left-out content, then the phone
# trim); the default is Early Access.
preset="${ANDROID_PRESET:-Android Early Access}"
mkdir -p "$out"

echo "== 1. the build tree: $tree"
rsync -a --delete --exclude .git --exclude build --exclude design --exclude .plan_upload "$repo/" "$tree/"
cd "$tree"

echo "== 1b. the old 12 launch drivers' models (Nov 29, Rauel: Android keeps them for good)"
# The HD models (Nov 28, 2K/4K textures, 55k triangles) are PC only. The phone
# gets the models from deffeb8, the last commit before the swap, straight
# from git history (no extra copies in the game folder).
for m in amelia_bee anthony casandra chase noah olivia samantha snakes tabitha tyrone vincenzo wilson; do
	git -C "$repo" show "deffeb8:assets/models/tripo_cast/$m.glb" > "assets/models/tripo_cast/$m.glb"
done

echo "== 2. ETC2/ASTC, version $code"
python3 - "$code" "$preset" <<'PY'
import re, sys
code = sys.argv[1]
preset = sys.argv[2]
p = "project.godot"
s = open(p).read()
if "textures/vram_compression/import_etc2_astc" not in s:
    if "\n[rendering]\n" in s:
        s = s.replace("\n[rendering]\n", "\n[rendering]\n\ntextures/vram_compression/import_etc2_astc=true\n", 1)
    else:
        s += "\n[rendering]\n\ntextures/vram_compression/import_etc2_astc=true\n"
s = re.sub(r'(\[application\]\n)', r'\1\nconfig/build_stamp="android-%s"\n' % code, s, count=1)
open(p, "w").write(s)
p = "export_presets.cfg"
s = open(p).read()
i = s.index('name="%s"' % preset)
# (to the next preset: its own [preset.N.options] part, where the version is, comes first)
m = re.compile(r"\n\[preset\.\d+\]\n").search(s, i)
j = m.start() if m else len(s)
block = re.sub(r"^version/code=\d+", "version/code=%s" % code, s[i:j], flags=re.M)
open(p, "w").write(s[:i] + block + s[j:])
if "version/code=%s" % code not in block:
    sys.exit("android_build: couldn't set the version code")
PY

if [ "$preset" = "Android Demo" ]; then
  echo "== 3a. the Demo's left-out content (demo_trim.py --write)"
  python3 -I tools/release/demo_trim.py --write | tail -4
fi
echo "== 3. textures, JPGs, music"
python3 -I tools/release/demo_trim.py --phone --limit 512 --write | tail -4
echo "== 3b. painted signs 256 px, museum paintings 512 px (Nov 26, Rauel: no more than +25 MB)"
python3 - <<'PY'
import glob, re
for pat, cap in (("assets/signs/*.webp.import", 256), ("assets/textures/paintings/*.jpg.import", 512)):
    n = 0
    for imp in glob.glob(pat):
        t = open(imp).read()
        if re.search(r"^process/size_limit=", t, re.M):
            t = re.sub(r"^process/size_limit=\d+", "process/size_limit=%d" % cap, t, flags=re.M)
        else:
            t = t.replace("[params]\n", "[params]\n\nprocess/size_limit=%d\n" % cap, 1)
        open(imp, "w").write(t)
        n += 1
    print("%s: %d capped at %d px" % (pat, n, cap))
PY
echo "== 4. pictures"
python3 -I tools/release/android_pictures.py "$tree"
echo "== 5. models"
find assets -name '*.glb' -print0 | xargs -0 python3 -I tools/release/glb_shrink.py 512

echo "== 6. import"
"$godot" --headless --editor --import --quit --path . > android_import.log 2>&1 || true
"$godot" --headless --editor --import --quit --path . >> android_import.log 2>&1 || true

echo "== smoke test"
rm -f android_check.pck
"$godot" --headless --path . --export-pack "$preset" android_check.pck > android_pack.log 2>&1 || true
demo_flag=""; [ "$preset" = "Android Demo" ] && demo_flag="--demo"
"$godot" --headless --main-pack android_check.pck -s "$tree/tools/tests/android_smoke_test.gd" -- --no-dev $demo_flag > android_smoke.out 2> android_smoke.err || true
grep ANDROID_SMOKE android_smoke.out || true
if ! grep -q "ANDROID_SMOKE_DONE loaded=[0-9]* failed=0" android_smoke.out || grep -iE "Cannot open|Failed loading|No loader|SCRIPT ERROR" android_smoke.err | head -5; then
  echo "The Android build is missing something (above)."; exit 1
fi
rm -f android_check.pck

echo "== the APK"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$ks"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=overscalerc2
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$ks_pass_file")"
"$godot" --headless --path . --export-release "$preset" "$out/OverscaleRC2.apk" > android_export.log 2>&1 || true
[ -s "$out/OverscaleRC2.apk" ] || { echo "The export failed: see $tree/android_export.log"; tail -20 android_export.log; exit 1; }
apksigner verify --print-certs "$out/OverscaleRC2.apk" | head -3
ls -la "$out/OverscaleRC2.apk"
sha256sum "$out/OverscaleRC2.apk"
