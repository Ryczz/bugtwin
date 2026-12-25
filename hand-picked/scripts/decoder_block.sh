#!/bin/bash
# Tests only the compressed-instruction decoder block, over all 65,536 inputs. decoder_block.sh <repo> <commit>
. "$(dirname "$0")/env.sh"; repo=$1; c=$2; D="$KIT/build/dec_${repo}_$c"; rm -rf "$D"; mkdir -p "$D/src"; git -C "$DESIGNS/$repo" archive "$c" | tar x -C "$D/src"; cd "$D"
f=$(find src -name '*compressed_decoder.sv' | head -1); m=$(grep -oE "^module +\w+" "$f" | awk '{print $2}')
pk=$(find src -name 'ibex_pkg.sv' -o -name '*ibex_defines*.sv' -o -name 'riscv_defines.sv' -o -name 'zeroriscy_defines.sv' | sort -u); ap=$(find src -name '*apu_core_package.sv' | head -1)
fp=""; grep -q fpnew_pkg $pk && fp="$STUBS/pk/fpnew_pkg.sv"; x=""; grep -q clk_i "$f" && x="-DHASCLK"
inc="$(find src -name prim_assert.sv -printf '-I%h ') $(find src -type d -name include -printf '-I%p ')"
verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD -DSYNTHESIS -DDUT=$m $x $inc -Isrc --top-module tb -Mdir obj -o ../sim $fp $ap $pk "$f" "$KIT/tb/tbcdec.sv" > build.log 2>&1
./sim | grep reserved || echo BUILDFAIL
