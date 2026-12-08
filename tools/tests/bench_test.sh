#!/usr/bin/env bash
# The graphics bench, end to end the way Bench.bat runs it (Dec 8, Rauel Q7):
# a launch per step until the continue flag is gone, then a pretend crash and a
# resume, then a start after a finished run. Real Forward+ (software Vulkan in
# the cloud: proves the script, the files and the page, not the speed).
#   tools/tests/bench_test.sh        (about 10 minutes on 2 cores)
cd "$(dirname "$0")/../.." || exit 1
export BENCH_DIR="${BENCH_DIR:-/tmp/bench_t}" BENCH_SIZE=480x270
rm -rf "$BENCH_DIR"; mkdir -p "$BENCH_DIR"
run() {   # run <case>
  CASE="$1" timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 480x270 \
    --rendering-method forward_plus --rendering-driver vulkan -s res://tools/tests/bench_test.gd 2>&1 \
    | grep -E "^(PASS|FAIL|BENCH_TEST|BENCH |LAUNCH|SCRIPT ERROR|ERROR: .*bench)" 
}
loop() {
  for i in $(seq 1 12); do
    run launch
    [ -f "$BENCH_DIR/continue.flag" ] || return 0
  done
  echo "FAIL  the loop never ended"
}
{
  run unit
  loop
  run check_run
  run crash
  loop
  run check_resumed
  sleep 1.5
  run empty
  run check_two_folders
} | tee /tmp/bench_test_all.log
echo "TOTAL: $(grep -c '^PASS' /tmp/bench_test_all.log) passed, $(grep -c '^FAIL' /tmp/bench_test_all.log) failed"
[ "$(grep -c '^FAIL' /tmp/bench_test_all.log)" = 0 ]
