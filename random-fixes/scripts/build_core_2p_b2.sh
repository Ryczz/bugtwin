#!/bin/bash
# build_core_old.sh (build_core.sh for older Hazard3 bus names) <core> <commit> <label> [patchfile]   -> build/<core>_<label>/sim
. "$(dirname "$0")/env.sh"; set -e; H="$KIT"; R="$DESIGNS"
core=$1; c=$2; lab=$3; patch=$4; D=$H/build/b2_${core}_$lab; rm -rf $D; mkdir -p $D/src
case $core in h3) repo=Hazard3;paths="hdl";; ibex) repo=ibex;paths="rtl vendor/lowrisc_ip";; cvp) repo=cv32e40p;paths="rtl bhv";; cvs) repo=cv32e40s;paths="rtl bhv";; esac
P=""; for p in $paths; do git -C "$R/$repo" cat-file -e "$c:$p" 2>/dev/null && P="$P $p"; done; git -C "$R/$repo" archive $c $P | tar x -C $D/src
if [ -n "$patch" ]; then (cd $D/src && patch -p1 -s < "$H/patches/$patch.patch"); fi
cd $D
# compile-only: one May 2022 Hazard3 version uses a wire a few lines before declaring it; move the declaration up, as Hazard3's own change 0e46257 did
[ $core = h3 ] && python3 - <<'PY'
import re
p='src/hdl/hazard3_core.v'; s=open(p).read(); d='wire x_exec_pmp_fail;\n'
if s.count(d)==1 and re.search(r'\bx_exec_pmp_fail\b',s).start()<s.index(d)+5:
    s=s.replace(d,''); i=s.index(');\n',s.index('module hazard3_core'))+3; open(p,'w').write(s[:i]+d+s[i:])
PY
F="--binary --timing -O3 --x-assign 0 --x-initial 0 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD -Wno-UNOPTFLAT -Wno-ZEROREPL -j 2 --top-module tb -Mdir obj -o ../sim -DSYNTHESIS"
def=OBI; if [ $core = h3 ]; then def=H3; fi
python3 $H/scripts/geninst_2p.py $core src > inst.svh
[ $core = h3 ] && sed -i "s/\.hexokay(1.b1)/.hexokay(hexok)/; s/\.hexcl()/.hexcl(hexcl)/" inst.svh
verilator $F -D$def -I. $(cat files.f) $H/tb/tb_b2_2p.sv > build.log 2>&1
test -x sim && echo "built b2_${core}_$lab"
