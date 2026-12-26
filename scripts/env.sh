# Shared settings. Every script loads this first. A folder that calls it sets KIT (hand-picked or random-fixes) itself.
export ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export DESIGNS="${DESIGNS:-$ROOT/designs}"          # the downloaded public designs
export STUBS="$ROOT/stubs"                          # small stand-ins for parts the tests do not need
export OSSCAD="${OSSCAD:-$HOME/oss-cad-suite}"      # the chip tools
# The scripts delete and rebuild their own folders, so a space in one of these paths could make them delete the wrong one. Stop before doing anything
for p in "$ROOT" "$DESIGNS" "$OSSCAD" "${OFF:-}"; do case $p in *[[:space:]\*\?\[]*) echo "STOP: this path contains a space or one of * ? [ : $p"; echo "Move the release to a simple folder, for example ~/bugtwin, and run it again."; exit 1;; esac; done
[ -x "$OSSCAD/bin/verilator" ] || { echo "STOP: chip tools not found in $OSSCAD (see README, step 1)"; exit 1; }
export PATH="$OSSCAD/bin:/usr/lib/ccache:$PATH"
for t in riscv64-unknown-elf-gcc git python3 patch make g++; do command -v $t >/dev/null || { echo "STOP: $t is not installed (see README, step 1)"; exit 1; }; done
