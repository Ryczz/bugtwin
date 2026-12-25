#!/bin/bash
# Runs the official RISC-V tests on chips with and without each known mistake. First time: about 1.5 GB of downloads.
. "$(dirname "$0")/env.sh"; mkdir -p "$OFF"; bash "$HERE/setup.sh" || exit 1
python3 "$HERE/check.py" 2>&1 | tee "$OFF/official_check.txt"; a=${PIPESTATUS[0]}
python3 "$HERE/random_fixes.py" 2>&1 | tee "$OFF/official_random.txt"; b=${PIPESTATUS[0]}
[ $a = 0 ] && [ $b = 0 ] && echo "OFFICIAL TESTS: ALL MATCH" || { echo "OFFICIAL TESTS: SOMETHING DIFFERS"; exit 1; }
