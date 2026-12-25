#!/bin/bash
# Downloads the official RISC-V tests and the tools they need, then builds the test programs. Safe to run again.
. "$(dirname "$0")/env.sh"; set -e; mkdir -p "$OFF/tools/bin"; cd "$OFF"
[ -x "$OSSCAD/bin/verilator" ] || { echo "STOP: chip tools not found in $OSSCAD"; exit 1; }
[ -d "$DESIGNS/cva6" ] || { echo "STOP: run  bash scripts/get_designs.sh  first"; exit 1; }
get(){ [ -f "$1" ] || { curl -fL --retry 8 --retry-all-errors -C - -o "$1.part" "$2" && mv "$1.part" "$1"; }; }
get sail.tgz https://github.com/riscv/sail-riscv/releases/download/0.17.1/sail-riscv-Linux-x86_64.tar.gz
get gcc.tgz https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases/download/v15.2.0-1/xpack-riscv-none-elf-gcc-15.2.0-1-linux-x64.tar.gz
[ -d tools/sail-riscv-Linux-x86_64 ] || tar xzf sail.tgz -C tools
[ -d tools/xpack-riscv-none-elf-gcc-15.2.0-1 ] || tar xzf gcc.tgz -C tools
for f in tools/xpack-*/bin/riscv-none-elf-*; do b=$(basename "$f"); ln -sf "$OFF/$f" "tools/bin/riscv64-unknown-elf-${b#riscv-none-elf-}"; done
ln -sf "$OFF/tools/sail-riscv-Linux-x86_64/bin/sail_riscv_sim" tools/bin/
[ -x tools/venv/bin/uv ] || { python3 -m venv tools/venv && tools/venv/bin/pip -q install uv; }
grab(){ # folder url commit depth : fetch exactly one public version, with retries
 [ -d "$1/.git" ] || git init -q "$1"
 for i in 1 2 3 4 5 6 7 8; do git -C "$1" cat-file -e "$3^{commit}" 2>/dev/null && return 0; git -C "$1" fetch -q --depth "$4" "$2" "$3" || sleep 5; done; echo "STOP: could not download $3 from $2"; return 1; }
ARCH=7d50bc42953882c94ba2dd6e656682c18172e2fc
grab arch https://github.com/riscv/riscv-arch-test $ARCH 1; git -C arch checkout -q $ARCH
for c in ba0c83c657a21f2e9946cf02cbc6c8d3d9a7dab6 8f5877985c853da132c969a6526ffc447c255d6f a1d1320b21b2fc90b09b748c0417d4947cbbf82e a84742abd490efe27f8ff402b52d025cf84d9e64; do
 # depth 2 also brings the version just before the fix
 git -C Hazard3 cat-file -e "$c^" 2>/dev/null || { git -C Hazard3 cat-file -e "$c" 2>/dev/null || grab Hazard3 https://github.com/Wren6991/Hazard3 $c 2; }; done
S=$(git -C Hazard3 ls-tree ba0c83c scripts | awk '{print $3}'); U=$(git -C Hazard3 show ba0c83c:.gitmodules | awk '/path = scripts$/{f=1} f&&/url/{print $3; exit}')
grab scripts "${U:-https://github.com/Wren6991/fpgascripts}" $S 1; git -C scripts checkout -q $S
echo "downloads ready"
cd arch; UV="$OFF/tools/venv/bin/uv"
cp -r "$HERE/configs/cva6_no_supervisor" config/cores/cva6/mu 2>/dev/null || true
[ -f .made ] || { $UV run testgen testplans -o tests --jobs 0 > ../testgen.log 2>&1 && touch .made; }
# second copy: start-up opens memory with NAPOT, because Hazard3 of 2024 had no TOR mode
[ -d tests_napot ] || { cp -r tests tests_napot; sed -i 's/#ifdef UDB_PMP_TOR_SUPPORTED/#if defined(UDB_PMP_TOR_SUPPORTED) \&\& !defined(UDB_PMP_NAPOT_SUPPORTED)/' tests_napot/env/rvtest_setup.h; }
H3=config/cores/hazard3/hazard3-rv32imacb-u-pmp/test_config.yaml
act(){ d=$1; shift; [ -f $d.done ] || { $UV run act "$@" --workdir $d --keep-going > ../$d.log 2>&1 && touch $d.done; tail -1 ../$d.log; }; }
act work_h3 $H3 --test-dir tests --exclude Sm_Zicntr,U_Zicntr
act work_h3n $H3 --test-dir tests_napot --extensions Interrupts,Sm,U,I,Exceptions --exclude Sm_Zicntr,U_Zicntr
act work_s config/cores/cva6/fpga_linux_cv32a6/test_config.yaml --test-dir tests --extensions Sm
act work_mu config/cores/cva6/mu/test_config.yaml --test-dir tests --extensions PMP,Sm,U,Exceptions,Interrupts,I --exclude Sm_Zicntr,U_Zicntr
echo "SETUP DONE"
