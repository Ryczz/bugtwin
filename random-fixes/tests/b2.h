/* Batch 2 helpers. All tests run in machine mode with LOCKED regions, so they also run on designs whose user mode is missing or unfinished. */
#include "common.h"
#define LR_T5_A0 .word 0x10052f2f   /* lr.w t5,(a0) */
#define SC_T6_A1_A0 .word 0x18b52faf /* sc.w t6,a1,(a0) */
/* Lock 64 bytes at P with no permissions at all (NAPOT, so no TOR is needed). No PMP -> "feature missing" */
.macro LOCKP
 la s6,none; li s1,0
 la t0,P; srli t0,t0,2; ori t0,t0,7; csrw pmpaddr0,t0; li t0,0x98; csrw pmpcfg0,t0; csrr t1,pmpcfg0; LOG t1; bne t1,t0,none
 la s6,unexpected; nop; nop; nop; nop
.endm
/* jump to addr; continue behind this macro after the trap. s2=cause s3=where */
.macro TRY addr
 li s2,0; li s3,0; la s6,8f; la t0,\addr; jr t0
8: la s6,unexpected
.endm
/* control: cause and place must be exactly these, else "could not tell" (CODE 7) */
.macro WANT cause addr
 li t0,\cause; bne s2,t0,ctlbad; la t0,\addr; bne s3,t0,ctlbad
.endm
.macro BIT b
 ori s1,s1,\b
.endm
.macro ENDINGS
 LOG s1; bnez s1,bad; DONE 0
bad: DONE 1
none: DONE 2
ctlbad: LOG s2; LOG s3; LOG s1; DONE 7
odd: LOG s2; LOG s3; LOG s1; DONE 6     /* neither right nor the mistake we look for */
#include "end.h"
.endm
.macro CLEARIRQ
 sw x0,8(s0); 1: csrr t1,mip; andi t1,t1,8; bnez t1,1b
.endm
.macro RAISEIRQ
 li t0,1; sw t0,8(s0); 1: csrr t1,mip; andi t1,t1,8; beqz t1,1b
.endm
