#!/bin/bash
# build_h3.sh <version> <name> [rule in plant.py, or name of a patch in random-fixes/patches] : the newest official bench around that version's chip code
. "$(dirname "$0")/env.sh"
v=$1; n=$2; d=$OFF/h3/$n; rm -rf $d; mkdir -p $d; R=$OFF/Hazard3
git -C $R archive ba0c83c test/sim/tb_common test/sim/tb_verilator test/sim/project_paths.mk test/project_paths.mk project_paths.mk 2>/dev/null | tar x -C $d
git -C $R archive $v hdl | tar x -C $d; cp -r $OFF/scripts $d/scripts; ls $d/hdl >/dev/null || exit 1
sed -i 's/vcd->dump(\(2ull \* cycle[^)]*\))/vcd->dump((uint64_t)(\1))/' $d/test/sim/tb_verilator/tb.cpp
H=$d/test/sim/tb_common/hdl; C=$H/config_act.vh; cp $H/config_default.vh $C
sp(){ sed -i "s/^\(localparam $1 *= \).*;/\1$2;/" $C; }
sp RESET_VECTOR "32'h80000000"; sp PMP_REGIONS 16; sp MVENDORID_VAL "32'h00000000"; sp MCONFIGPTR_VAL "32'h00000000"
for e in ZCMP ZILSD ZCLSD ZIBI XH3IRQ XH3BEXTM XH3PMPM XH3POWER XH3SFX; do sp EXTENSION_$e 0; done
grep -q MHARTID_VAL $d/hdl/hazard3_config_inst.vh && echo "localparam MHARTID_VAL = 32'h0;" >> $C
sed -i 's/input wire \[NUM_IRQS-1:0\] irq/input wire [31:0] irq/' $H/tb.v
grep -q FAST_BRANCHCMP $d/hdl/hazard3_config_inst.vh && echo 'localparam FAST_BRANCHCMP = 1;' >> $C
grep -q MIMPID_VAL $d/hdl/hazard3_config_inst.vh && echo "localparam MIMPID_VAL = 32'h810200a0;" >> $C
sed -i -E 's/\{PMP_REGIONS\{/{(PMP_REGIONS > 0 ? PMP_REGIONS : 1){/' $d/hdl/hazard3_config.vh
# ports the older chip does not have
for p in fence_i_vld fence_d_vld fence_rdy mhartid_val eco_version; do grep -qw $p $d/hdl/hazard3_cpu_2port.v || sed -i "/^\s*\.$p /d" $H/tb.v; done
if [ -f "$ROOT/random-fixes/patches/$3.patch" ]; then patch -p1 -d $d -i "$ROOT/random-fixes/patches/$3.patch" >/dev/null || exit 1; elif [ -n "$3" ]; then python3 "$HERE/plant.py" $d/hdl $3 || exit 1; fi
cd $d/test/sim/tb_verilator; J=${J:-1}
sed -i 's/--cc --trace/--cc --trace -Wno-fatal/' Makefile; make CONFIG=act vcc > $d/log 2>&1 && make -j$J -C build-tb-act/obj_dir -f Vtb.mk VERILATOR_ROOT=$(verilator --getenv VERILATOR_ROOT) >> $d/log 2>&1 && touch build-tb-act/vlib.touch && make CONFIG=act >> $d/log 2>&1
cp tb-act $d/tb 2>/dev/null && echo "$n built" || { echo "$n FAILED (see $d/log)"; grep -m8 -E "%Error|error:" $d/log; }
