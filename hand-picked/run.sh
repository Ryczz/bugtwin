#!/bin/bash
# bash run.sh        all 93 checks          bash run.sh P05     one pair
. "$(dirname "$0")/scripts/env.sh"; [ -f "$STUBS/pk/fpnew_pkg.sv" ] || { echo "STOP: run  bash scripts/get_designs.sh  first"; exit 1; }
mkdir -p "$KIT/build"; exec 9>"$KIT/build/.lock"; flock -n 9 || { echo "STOP: another run is still busy in this folder. Two at once would overwrite each other"; exit 1; }
bash "$KIT/scripts/asm.sh" && python3 "$KIT/scripts/run_all.py" "$@"
