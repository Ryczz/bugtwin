#!/bin/bash
# build_core.sh <core> <commit> <label> [patchfile]   -> build/<core>_<label>/sim
. "$(dirname "$0")/env.sh"; set -e; H="$KIT"; R="$DESIGNS"
core=$1; c=$2; lab=$3; patch=$4; D=$H/build/b2_${core}_$lab; rm -rf $D; mkdir -p $D/src
case $core in h3) repo=Hazard3;paths="hdl";; ibex) repo=ibex;paths="rtl vendor/lowrisc_ip";; cvp) repo=cv32e40p;paths="rtl bhv";; cvs) repo=cv32e40s;paths="rtl bhv";; esac
P=""; for p in $paths; do git -C "$R/$repo" cat-file -e "$c:$p" 2>/dev/null && P="$P $p"; done; git -C "$R/$repo" archive $c $P | tar x -C $D/src
if [ -n "$patch" ]; then (cd $D/src && patch -p1 -s < "$H/patches/$patch.patch"); fi
cd $D
F="--binary --timing -O3 --x-assign 0 --x-initial 0 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD -Wno-UNOPTFLAT -Wno-ZEROREPL -j 2 --top-module tb -Mdir obj -o ../sim -DSYNTHESIS"
def=OBI; if [ $core = h3 ]; then def=H3; fi
python3 $H/scripts/geninst.py $core src > inst.svh
[ $core = h3 ] && sed -i "s/\.hexokay(1.b1)/.hexokay(hexok)/; s/\.hexcl()/.hexcl(hexcl)/" inst.svh
verilator $F -D$def -I. $(cat files.f) $H/tb/tb_b2.sv > build.log 2>&1
test -x sim && echo "built b2_${core}_$lab"
