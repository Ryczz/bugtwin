#!/bin/bash
# Repeats every result except the official RISC-V tests, then compares with dataset/. P=2 builds two chips at a time instead of four.
cd "$(dirname "$0")" || exit 1; . scripts/env.sh; t0=$(date +%s); say(){ echo; echo "=== $1 ($(( ($(date +%s)-t0)/60 )) min)"; }; rm -rf results; mkdir -p results; bad=0
say "1. Download the public designs";            bash scripts/get_designs.sh || exit 1; t1=$(date +%s)
say "2. The 17 hand-picked pairs, 93 checks";    bash hand-picked/run.sh || bad=1
say "3. The 6 random fixes, 118 chips";          bash random-fixes/run.sh || bad=1
say "4. Tables, compared with dataset/";         python3 scripts/make_tables.py || bad=1
say "5. The totals in README.md and RESULTS.md"; python3 scripts/check_totals.py || bad=1
say "6. The CVA6 debugger hang, 2 chips";        bash cva6-debug-hang/run.sh || bad=1
echo; echo "download $((t1-t0)) seconds, everything else $(( $(date +%s)-t1 )) seconds"
[ $bad = 0 ] && echo "EVERYTHING MATCHES" || { echo "SOMETHING DIFFERS, see above"; exit 1; }
