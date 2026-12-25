/* Fix 27a. A load or store that may not be executed must not reach memory. */
#include "b2.h"
main: INIT
 LOCKP
 la a0,V; li a3,MMIO+0x40
 /* controls: the same two instructions where they are allowed really do write and read */
 li a1,0x11111111; TRY G
 WANT 11 G+4
 lw t0,0(a0); bne t0,a1,ctlbad
 li a2,0; TRY G+8
 WANT 11 G+12
 li t0,0x5ead0000; bne a2,t0,ctlbad; lw s7,0x48-0x40(a3); LOG s7; li t0,1; bne s7,t0,ctlbad
 /* 1: jump to a refused store   2: run into it   4: refused load still reads the device   8: it changes the register */
 li a1,0x22222222; TRY P
 WANT 1 P
 fence; lw t0,0(a0); bne t0,a1,1f; BIT 1
1: li a1,0x33333333; TRY P-4
 WANT 1 P
 fence; lw t0,0(a0); bne t0,a1,1f; BIT 2
1: li a2,0; TRY P+8
 WANT 1 P+8
 lw t0,0x48-0x40(a3); LOG t0; beq t0,s7,1f; BIT 4
1: beqz a2,1f; BIT 8
1: ENDINGS
.macro BODY
 sw a1,0(a0); ecall; lw a2,0(a3); ecall
.endm
.org 0x12000-4
 nop
P: BODY
.org 0x12100-4
 nop
G: BODY
.org 0x12200
V: .word 0
