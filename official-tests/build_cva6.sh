#!/bin/bash
# build_cva6.sh <commit> <label> [patch]
. "$(dirname "$0")/env.sh"; R="$DESIGNS/cva6"   # same recipe as the first kit, with the official memory layout
c=$1; D=$OFF/cva6/$2; rm -rf $D; mkdir -p $D/src; P0=""; for p in core common vendor config/target corev_apu/include; do git -C $R cat-file -e $c:$p 2>/dev/null && P0="$P0 $p"; done; git -C $R archive $c $P0 | tar x -C $D/src
for pair in core/cache_subsystem/hpdcache:hpdcache core/cvfpu:cvfpu; do s=${pair%%:*}; g=$DESIGNS/${pair##*:}; h=$(git -C $R ls-tree $c $s | awk '{print $3}')
 [ -n "$h" ] && git -C $g cat-file -e $h 2>/dev/null && { mkdir -p $D/src/$s; git -C $g archive $h | tar x -C $D/src/$s; }; done
[ -n "$3" ] && (cd $D/src && f="$HERE/files/$3.patch"; [ -f "$f" ] || f="$ROOT/random-fixes/patches/$3.patch"; patch -p1 -s < "$f")
cd $D; T=profile_perf32_axi; [ -d src/config/target/$T ] || OLD=1
[ -n "$OLD" ] || sed -E 's/SoftwareInterruptEn: bit.\(0\)/SoftwareInterruptEn: bit'"'"'(1)/; s/RVF: bit.\(1\)/RVF: bit'"'"'(0)/' src/config/target/$T/rtl_cfg_pkg.sv > cfg.sv
P=src/core/cache_subsystem/hpdcache/rtl/src/hpdcache_pkg.sv
# compile shim: CVA6 sets a "bufferable" label that this cache version does not declare; the cache never reads it
[ -f $P ] && ! grep -q "logic bufferable" $P && sed -i '0,/logic uncacheable;/s//logic bufferable; logic uncacheable;/' $P
T1=src/core/cache_subsystem/hpdcache/rtl/include/hpdcache_typedef.svh
[ -f $T1 ] && ! grep -q mem_req_bufferable $T1 && sed -i "0,/logic  *mem_req_cacheable;/s//logic mem_req_bufferable; logic mem_req_cacheable;/" $T1
if [ -n "$OLD" ]; then T=cv32a6_imac_sv32
cp src/core/include/${T}_config_pkg.sv cfg.sv; EXTRA="$EXTRA -DOLD"; fi
export CVA6_REPO_DIR=src HPDCACHE_DIR=src/core/cache_subsystem/hpdcache TARGET_CFG=$T
python3 -I $ROOT/hand-picked/scripts/flat.py src/core/Flist.cva6 | sed "s#src/config/target/$T/rtl_cfg_pkg.sv#cfg.sv#; s#src/core/include/${T}_config_pkg.sv#cfg.sv#" > files.f
[ -n "$OLD" ] && sed -i "/hpdcache/d" files.f
cat > inst.svh <<'EOI'
  cva6_example_axi dut (.clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80000000),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(tirq),.debug_req_i(dbg_req),.rvfi_probes_o(),.cvxif_req_o(),.cvxif_resp_i('0),.noc_req_o(q),.noc_resp_i(p),.dcls_alarm_o());
EOI
[ -n "$OLD" ] && cat > inst.svh <<'EOI'
  cva6 #(.CVA6Cfg(C),.axi_ar_chan_t(axi_ar_chan_t),.axi_aw_chan_t(axi_aw_chan_t),.axi_w_chan_t(axi_w_chan_t),.b_chan_t(axi_b_chan_t),.r_chan_t(axi_r_chan_t),.noc_req_t(noc_req_t),.noc_resp_t(noc_resp_t)) dut (.clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80000000),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(tirq),.debug_req_i(dbg_req),.rvfi_probes_o(),.cvxif_req_o(),.cvxif_resp_i('0),.noc_req_o(q),.noc_resp_i(p));
EOI
verilator --binary --timing -O3 --x-assign 0 --x-initial 0 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD -Wno-UNOPTFLAT -Wno-BLKANDNBLK --no-assert $EXTRA -j 2 --top-module tb -Mdir obj -o ../sim -I. $(cat files.f) $HERE/files/tb_cva6.sv > build.log 2>&1
test -x sim && echo "$2 built" || { echo "$2 FAILED"; grep %Error build.log | head -${N:-8}; }
