#!/bin/bash
# Builds the 118 chips of the random fixes and runs every test on them
. "$(dirname "$0")/scripts/env.sh"; [ -f "$STUBS/pk/fpnew_pkg.sv" ] || { echo "STOP: run  bash scripts/get_designs.sh  first"; exit 1; }
mkdir -p "$KIT/build"; exec 9>"$KIT/build/.lock"; flock -n 9 || { echo "STOP: another run is still busy in this folder. Two at once would overwrite each other"; exit 1; }
bash "$KIT/scripts/asm.sh" && python3 "$KIT/scripts/run_all.py"
