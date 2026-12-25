/* No fence after the stepped part: on a broken chip fence waits forever, which would hide the answer. */
/* Fix 4. Single-stepping over a store must lose neither that store nor the next one (the debugger's own).
   Debug program at 0x10800 saves the PC and dcsr as its very first stores each time the chip stops. */
#include "common.h"
#ifdef NOSTORE
#define ST(r,a) nop
#else
#define ST(r,a) sw r,a
#endif
#define TAB 0x9000
#define DAT 0x8000
#define SENT 0x5e5e5e5e
.macro CHK k kind          /* entry k: written on the stop just before instruction k */
 lw t1,8*\k(t4); la t2,step_start+4*\k; beq t1,t2,7f; li t2,SENT; bne t1,t2,odd
 .if \kind==0
 j ctlbad
 .else
 ori s1,s1,1<<\k
 .endif
7:
.endm
main: INIT
 li t0,TAB; li t1,SENT; li t2,128; 1: sw t1,0(t0); addi t0,t0,4; addi t2,t2,-1; bnez t2,1b
 li s1,DAT; sw t1,0(s1); sw t1,64(s1); sw t1,128(s1); sw t1,192(s1); fence
 li a0,0x11111111; li a1,0x22222222; li a2,0x33333333; li a3,0x44444444
 li s7,0; li s9,TAB; la s11,step_end
 li t0,1; sw t0,12(s0)             /* ask for debug mode */
w: beqz s7,w
step_start:
 nop                               /* 0 */
 nop                               /* 1 */
 ST(a0,0(s1))                     /* 2: the stop before 3 follows a store */
 nop                               /* 3 */
 ST(a1,64(s1))                     /* 4 */
 ST(a2,128(s1))                     /* 5: back to back */
 ST(a3,192(s1))                     /* 6 */
 nop                               /* 7 */
step_end: nop
 nop; nop; nop; nop
 LOG s7; li t0,9; blt s7,t0,ctlbad; li t0,39; bgt s7,t0,ctlbad
 addi t4,s7,-9; slli t4,t4,3; li t0,TAB; add t4,t4,t0
 lw t1,8*2+4(t4); LOG t1; srli t1,t1,6; andi t1,t1,7; li t0,4; bne t1,t0,ctlbad  /* control: it stopped because of stepping */
 mv s8,s1; li s1,0
 CHK 1 0
 CHK 2 0
 CHK 4 0
 CHK 8 0
 CHK 3 1
 CHK 5 1
 CHK 6 1
 CHK 7 1
#ifndef NOSTORE
 lw t1,0(s8); beq t1,a0,1f; ori s1,s1,0x100   /* the stepped stores themselves */
1: lw t1,64(s8); beq t1,a1,1f; ori s1,s1,0x200
1: lw t1,128(s8); beq t1,a2,1f; ori s1,s1,0x400
1: lw t1,192(s8); beq t1,a3,1f; li t0,0x800; or s1,s1,t0
1:
#endif
 LOG s1; bnez s1,bad; DONE 0
bad: DONE 1
none: DONE 2
ctlbad: LOG s7; DONE 5
odd: LOG t1; DONE 6
#include "end.h"
.org 0x10800
 csrr s8,dpc
 sw s8,0(s9)                       /* the "next store" */
 csrr s8,dcsr
 sw s8,4(s9)
 addi s9,s9,8; addi s7,s7,1
 lui s10,0x40; sw zero,12(s10)     /* drop the debug request */
 csrr s8,dpc; xor s8,s8,s11; snez s8,s8; slti t6,s7,40; and s8,s8,t6; slli s8,s8,2   /* keep stepping until step_end */
 csrr t6,dcsr; andi t6,t6,-5; or t6,t6,s8; csrw dcsr,t6
 nop; nop
 dret
.org 0x10900
 dret
