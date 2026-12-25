#!/bin/bash
# Turns each small test program into a memory image
. "$(dirname "$0")/env.sh"; cd "$KIT"; mkdir -p build
for f in tests/*.S; do n=$(basename "$f" .S)
 riscv64-unknown-elf-gcc -march=rv32i_zicsr_zifencei -mabi=ilp32 -nostdlib -nostartfiles -T scripts/link.ld -Wl,--no-warn-rwx-segments -Itests "$f" -o "build/$n.elf" || { echo "FAILED to assemble $n"; exit 1; }
 riscv64-unknown-elf-objcopy -O binary "build/$n.elf" "build/$n.bin"
 python3 -c "import struct;b=open('build/$n.bin','rb').read();b+=b'\0'*(-len(b)%4);open('build/$n.hex','w').write('\n'.join('%08x'%w for (w,) in struct.iter_unpack('<I',b)))"
done; echo "$(ls build/*.hex | wc -l) test programs ready"
