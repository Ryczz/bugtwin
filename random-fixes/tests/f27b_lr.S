/* Fix 27b. A refused load must not be carried on as if it had run. Seen from a program: a refused load-reserved must not leave a reservation,
   so the store-conditional after it must not write. */
#include "b2.h"
main: INIT
 LOCKP
 la a0,V; li a1,0x11111111; la s6,noatom
 LR_T5_A0                    /* control 1: a proper pair writes. Illegal instruction = design has no such instructions */
 SC_T6_A1_A0
 la s6,unexpected; lw t0,0(a0); LOG t0; bne t0,a1,ctlbad
 li a1,0x22222222
 SC_T6_A1_A0                 /* control 2: a store-conditional on its own does not write */
 lw t0,0(a0); beq t0,a1,ctlbad
 li a1,0x33333333; TRY G     /* control 3: load-reserved, trap, store-conditional. Some designs drop the reservation on a trap: only noted */
 WANT 11 G+4
 SC_T6_A1_A0
 lw t0,0(a0); LOG t0
 li a1,0x44444444
 SC_T6_A1_A0                 /* make sure nothing is reserved now */
 lw t0,0(a0); beq t0,a1,ctlbad
 li a1,0x55555555; TRY P     /* 1: load-reserved that may not be executed */
 WANT 1 P
 SC_T6_A1_A0
 lw t0,0(a0); bne t0,a1,1f; BIT 1
1: SC_T6_A1_A0
 li s0,MMIO; li a1,0x77777777; TRY P-4     /* 4: the same, run into behind a slow division, when the fetch unit has nothing left to do */
 WANT 1 P
 SC_T6_A1_A0
 lw t0,0(a0); bne t0,a1,1f; BIT 4
1: SC_T6_A1_A0
 /* 2: load-reserved that may run but whose address is refused: machine mode borrows user mode's rights (MPRV), and user mode may touch nothing here */
 li t0,0x1800; csrc mstatus,t0; csrr t1,mstatus; and t1,t1,t0; bnez t1,2f     /* no user mode: skip this half */
 li a1,0x66666666; la s6,8f; li s2,0; li t0,0x20000; csrs mstatus,t0
mp: LR_T5_A0
 li s2,99; j 8f
8: li t0,0x20000; csrc mstatus,t0; li t0,0x1800; csrs mstatus,t0; la s6,unexpected
 LOG s2; la t0,mp; bne s3,t0,ctlbad; li t0,5; beq s2,t0,1f; WANT 7 mp   /* some CVA6 versions report 7 instead of 5. A different rule: noted, not judged */
1:
 SC_T6_A1_A0
 lw t0,0(a0); bne t0,a1,1f; BIT 2
2:
1: ENDINGS
noatom: li t0,2; bne s2,t0,ctlbad; DONE 2
.org 0x12000-4
 .word 0x02844e33            /* div t3,s0,s0 */
P: LR_T5_A0
 ecall
.org 0x12100
G: LR_T5_A0
 ecall
.org 0x12200
V: .word 0
