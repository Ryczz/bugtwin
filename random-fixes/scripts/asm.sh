#!/bin/bash
# Turns each small test program into a memory image
. "$(dirname "$0")/env.sh"; cd "$KIT"; mkdir -p build; n=0
for f in tests/*.S; do b=build/$(basename "$f" .S)
 riscv64-unknown-elf-gcc -march=rv32i_zicsr_zifencei -mabi=ilp32 -nostdlib -nostartfiles -T scripts/link.ld -Wl,--no-warn-rwx-segments -Itests "$f" -o $b.elf || { echo "FAILED to assemble $f"; exit 1; }
 riscv64-unknown-elf-objcopy -O binary $b.elf $b.bin
 python3 -I -c "import struct,sys;b=open(sys.argv[1]+'.bin','rb').read();b+=b'\0'*(-len(b)%4);open(sys.argv[1]+'.hex','w').write('\n'.join('%08x'%w for (w,) in struct.iter_unpack('<I',b)))" $b; n=$((n+1))
done; echo "$n test programs ready"
