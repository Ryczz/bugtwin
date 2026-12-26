#!/bin/bash
# bash run.sh     builds CVA6 twice (as published, and with trial_change.patch), runs five small programs on both and compares with expected.csv
H="$(cd "$(dirname "$0")" && pwd)"; . "$H/../scripts/env.sh"; set -e; C=bc70d82da186048a64b95060fb22f388895a2909; R="$DESIGNS/cva6"; B="$H/build"; T=fpga_linux_cv32a6
git -C "$R" cat-file -e "$C" 2>/dev/null || { echo "STOP: run  bash scripts/get_designs.sh  first"; exit 1; }
build(){ # name [patch]
 D="$B/$1"; rm -rf "$D"; mkdir -p "$D/src"; git -C "$R" archive $C core common vendor config/target | tar x -C "$D/src"
 for s in core/cvfpu:cvfpu core/cache_subsystem/hpdcache:hpdcache; do mkdir -p "$D/src/${s%%:*}"; git -C "$DESIGNS/${s##*:}" archive "$(git -C "$R" ls-tree $C "${s%%:*}" | awk '{print $3}')" | tar x -C "$D/src/${s%%:*}"; done
 cd "$D"; [ -z "$2" ] || (cd src && patch -p1 -s < "$2")
 # compile-only: this cache version does not declare a "bufferable" label that CVA6 sets. The cache never reads it
 P=src/core/cache_subsystem/hpdcache/rtl/src/hpdcache_pkg.sv; grep -q "logic bufferable" $P || sed -i '0,/logic uncacheable;/s//logic bufferable; logic uncacheable;/' $P
 P=src/core/cache_subsystem/hpdcache/rtl/include/hpdcache_typedef.svh; grep -q mem_req_bufferable $P || sed -i '0,/logic  *mem_req_cacheable;/s//logic mem_req_bufferable; logic mem_req_cacheable;/' $P
 CVA6_REPO_DIR=src HPDCACHE_DIR=src/core/cache_subsystem/hpdcache TARGET_CFG=$T python3 "$H/../hand-picked/scripts/flat.py" src/core/Flist.cva6 > files.f
 echo "  cva6_example_axi dut (.clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80000000),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(tirq),.debug_req_i(dbg_req),.rvfi_probes_o(),.cvxif_req_o(),.cvxif_resp_i('0),.noc_req_o(q),.noc_resp_i(p),.dcls_alarm_o());" > inst.svh
 verilator --binary --timing -O3 --x-assign 0 --x-initial 0 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD -Wno-UNOPTFLAT -Wno-BLKANDNBLK --no-assert -j 2 --top-module tb -Mdir obj -o ../sim -I. $(cat files.f) "$H/tb.sv" > build.log 2>&1 || true
 [ -x sim ] || { echo "BUILD FAILED, see $D/build.log"; exit 1; }; cp build.log ../build_$1.log; cd "$B"; }
asm(){ riscv64-unknown-elf-gcc -march=rv32i_zicsr_zifencei -mabi=ilp32 -nostdlib -nostartfiles -Wl,-Ttext=$2 -Wl,--no-warn-rwx-segments -Wl,-e$2 -I"$H/tests" "$H/tests/$1.S" -o $1.elf; riscv64-unknown-elf-objcopy -O binary $1.elf $1.bin
 python3 -c "b=open('$1.bin','rb').read();b+=b'\0'*(-len(b)%4);open('$1.hex','w').write('\n'.join('%08x'%int.from_bytes(b[i:i+4],'little') for i in range(0,len(b),4)))"; }
one(){ (timeout 100 ./$1/sim +prog=$2.hex +dm=dm.hex +tohost=$3 +max=200000 2>&1 || true) | tee $2.$1.log | grep -aoE "RESULT [A-Z]+" | cut -d' ' -f2; }
mkdir -p "$B"; cd "$B"; echo "building CVA6 twice"; build published; build trial "$H/trial_change.patch"; asm dm 0; head -1 "$H/expected.csv" > result.csv
for t in control_unlocked control_program_refused locked_debug_data locked_debug_area locked_noexec_everywhere; do asm $t 0x80000000; a=$(riscv64-unknown-elf-nm $t.elf | awk '$3=="tohost"{print $1}'); echo "$t,$(one published $t $a),$(one trial $t $a)" >> result.csv; done
column -s, -t result.csv 2>/dev/null || cat result.csv; echo; cmp -s result.csv "$H/expected.csv" && echo "ALL FIVE MATCH" || { echo "RESULTS DIFFER from expected.csv"; exit 1; }
