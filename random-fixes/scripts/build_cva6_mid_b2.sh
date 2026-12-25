#!/bin/bash
# build_cva6.sh <commit> <label> [patch]
. "$(dirname "$0")/env.sh"; H="$KIT"; R="$DESIGNS/cva6"
c=$1; D=$H/build/b2_cva6_$2; rm -rf $D; mkdir -p $D/src; P0=""; for p in core common vendor config/target corev_apu/include; do git -C $R cat-file -e $c:$p 2>/dev/null && P0="$P0 $p"; done; git -C $R archive $c $P0 | tar x -C $D/src
for pair in core/cache_subsystem/hpdcache:hpdcache core/cvfpu:cvfpu; do s=${pair%%:*}; g=$DESIGNS/${pair##*:}; h=$(git -C $R ls-tree $c $s | awk '{print $3}')
 [ -n "$h" ] && git -C $g cat-file -e $h 2>/dev/null && { mkdir -p $D/src/$s; git -C $g archive $h | tar x -C $D/src/$s; }; done
[ -n "$3" ] && (cd $D/src && patch -p1 -s < "$H/patches/$3.patch")
cd $D; T=profile_perf32_axi; [ -d src/config/target/$T ] || OLD=1
[ -n "$OLD" ] || sed -E 's/DmBaseAddress: 64.h0/DmBaseAddress: 64'"'"'h10000/; s/HaltAddress: 64.h800/HaltAddress: 64'"'"'h800/; s/ExceptionAddress: 64.h8[01][08]/ExceptionAddress: 64'"'"'h900/; s/SoftwareInterruptEn: bit.\(0\)/SoftwareInterruptEn: bit'"'"'(1)/; s/RVF: bit.\(1\)/RVF: bit'"'"'(0)/; s/RVB: bit.\(1\)/RVB: bit'"'"'(0)/' src/config/target/$T/rtl_cfg_pkg.sv > cfg.sv
P=src/core/cache_subsystem/hpdcache/rtl/src/hpdcache_pkg.sv
# compile shim: CVA6 sets a "bufferable" label that this cache version does not declare; the cache never reads it
[ -f $P ] && grep -q bufferable src/core/cache_subsystem/cva6_hpdcache_if_adapter.sv && ! grep -q "logic bufferable" $P && sed -i '0,/logic uncacheable;/s//logic bufferable; logic uncacheable;/' $P
T1=src/core/cache_subsystem/hpdcache/rtl/include/hpdcache_typedef.svh
[ -f $T1 ] && grep -rq bufferable src/core/cache_subsystem/*.sv && ! grep -q mem_req_bufferable $T1 && sed -i "0,/logic  *mem_req_cacheable;/s//logic mem_req_bufferable; logic mem_req_cacheable;/" $T1
if [ -n "$OLD" ]; then T=cv32a6_imac_sv32
sed -E "s/DmBaseAddress: 64.h0/DmBaseAddress: 64'h10000/; s/ExceptionAddress: 64.h808/ExceptionAddress: 64'h900/" src/core/include/${T}_config_pkg.sv > cfg.sv; EXTRA="$EXTRA -DOLD"; fi
export CVA6_REPO_DIR=src HPDCACHE_DIR=src/core/cache_subsystem/hpdcache TARGET_CFG=$T
python3 -I $H/scripts/flat.py src/core/Flist.cva6 | sed "s#src/config/target/$T/rtl_cfg_pkg.sv#cfg.sv#; s#src/core/include/${T}_config_pkg.sv#cfg.sv#" > files.f
[ -n "$OLD" ] && ! [ -d src/core/cache_subsystem/hpdcache/rtl/src ] && sed -i "/hpdcache/d" files.f
cat > inst.svh <<'EOI'
  cva6_example_axi dut (.clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(1'b0),.debug_req_i(dbg_req),.rvfi_probes_o(),.cvxif_req_o(),.cvxif_resp_i('0),.noc_req_o(q),.noc_resp_i(p),.dcls_alarm_o());
EOI
[ -n "$OLD" ] && cat > inst.svh <<'EOI'
  cva6 #(.CVA6Cfg(C),.axi_ar_chan_t(axi_ar_chan_t),.axi_aw_chan_t(axi_aw_chan_t),.axi_w_chan_t(axi_w_chan_t),.b_chan_t(axi_b_chan_t),.r_chan_t(axi_r_chan_t),.noc_req_t(noc_req_t),.noc_resp_t(noc_resp_t)) dut (.clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(1'b0),.debug_req_i(dbg_req),.rvfi_probes_o(),.cvxif_req_o(),.cvxif_resp_i('0),.noc_req_o(q),.noc_resp_i(p));
EOI
# step 5: which connector does this version have?
if [ -n "$OLD" ]; then HD=$(sed -n '/^module cva6/,/^);/p' src/core/cva6.sv); TAIL=".clk_i(clk),.rst_ni(rst_n),.boot_addr_i(32'h80),.hart_id_i('0),.irq_i('0),.ipi_i(soft_irq),.time_irq_i(1'b0),.debug_req_i(dbg_req),.cvxif_req_o(),.cvxif_resp_i('0)"
 if grep -q 'ariane_axi::req_t' <<<"$HD"; then EXTRA="$EXTRA -DIF22 -DIFOLD"; echo "  cva6 #(.ArianeCfg(C)) dut ($TAIL,.axi_req_o(q),.axi_resp_i(p));" > inst.svh
 elif grep -q 'type axi_ar_chan_t = struct' <<<"$HD" && ! grep -q build_config_pkg files.f; then EXTRA="$EXTRA -DIF23 -DIFOLD"; echo "  cva6 #(.CVA6Cfg(C),.axi_ar_chan_t(axi_ar_chan_t),.axi_aw_chan_t(axi_aw_chan_t),.axi_w_chan_t(axi_w_chan_t),.b_chan_t(axi_b_chan_t),.r_chan_t(axi_r_chan_t),.noc_req_t(noc_req_t),.noc_resp_t(noc_resp_t)) dut ($TAIL,.rvfi_o(),.noc_req_o(q),.noc_resp_i(p));" > inst.svh
 elif ! grep -q axi_ar_chan_t <<<"$HD"; then # settings for the mid-2025 snapshot: with address translation (MMU) on, its fetch unit and instruction cache wait for each other forever;
  # its own check wants a write buffer of at most 4 entries for a 4-bit bus ID. Both are ordinary settings of the chip.
  sed -i 's/ConfigMmuPresent = 1/ConfigMmuPresent = 0/; s/WtDcacheWbufDepth = 8/WtDcacheWbufDepth = 4/' cfg.sv; { echo '  typedef `RVFI_PROBES_INSTR_T(C) s5_pi_t; typedef `RVFI_PROBES_CSR_T(C) s5_pc_t; typedef struct packed { s5_pc_t csr; s5_pi_t instr; } s5_probes_t;'; echo "  cva6 #(.CVA6Cfg(C),.rvfi_probes_t(s5_probes_t),.noc_req_t(noc_req_t),.noc_resp_t(noc_resp_t)) dut ($TAIL,.rvfi_probes_o(),.noc_req_o(q),.noc_resp_i(p));"; } > inst.svh; fi
 # the cache settings package that ships with CVA6 itself but is not in its file list
 HP=src/core/include/cva6_hpdcache_default_config_pkg.sv; [ -f $HP ] && ! grep -q $HP files.f && sed -i "0,/hpdcache_pkg.sv/s##&#;/rtl\/src\/hpdcache_pkg.sv/i $HP" files.f; fi
verilator --binary --timing -O3 --x-assign 0 --x-initial 0 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD -Wno-UNOPTFLAT -Wno-BLKANDNBLK --no-assert $EXTRA -j 2 --top-module tb -Mdir obj -o ../sim -I. $(cat files.f) $H/tb/tbcva6_b2.sv > build.log 2>&1
test -x sim && echo built cva6_$2 || { echo FAILED cva6_$2; grep %Error build.log | head -${N:-8}; }
