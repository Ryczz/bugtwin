/* the stand-in for the debug ROM: 0x800 is where the chip goes on a halt, 0x810 on a fault in debug mode */
.option norvc
.org 0x700
 .word 0x55
.org 0x800
 j e
.org 0x810
 li s7,2; lui t6,0x10000; sw zero,0x20(t6); dret
.org 0x840
e: lui t6,0x10000; sw zero,0x20(t6); li s9,0; lw s9,0x700(zero); li s7,1; dret
