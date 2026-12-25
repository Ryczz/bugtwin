/* Fix 22. An enabled, waiting interrupt must be taken before the next instruction, also when that instruction could not be fetched. */
#include "b2.h"
main: INIT
 LOCKP
 TRY P                      /* control: without an interrupt the jump is refused, cause 1, at P */
 WANT 1 P
 RAISEIRQ
 li t0,8; csrw mie,t0
.macro VIAMRET addr
 li t0,0x1880; csrs mstatus,t0; csrci mstatus,8; la t0,\addr; csrw mepc,t0; li s2,0; li s3,0; la s6,8f; mret
8: la s6,unexpected
.endm
/* the rule: interrupt, with mepc = the refused instruction. The mistake: cause 1 there. Anything else is odd */
.macro RULE addr bit
 la t1,\addr; bne s3,t1,odd; li t0,1; bne s2,t0,5f; BIT \bit; j 6f
5: li t0,0x80000003; bne s2,t0,odd
6:
.endm
 VIAMRET G                  /* controls: the same interrupt in front of a good instruction */
 WANT 0x80000003 G
 csrci mstatus,8; TRY G-4
 WANT 0x80000003 G
 VIAMRET P                  /* 1: right after the return instruction */
 RULE P 1
 csrci mstatus,8; TRY P-4   /* 2: right after the instruction that switches interrupts on */
 RULE P 2
 ENDINGS
.org 0x12000-4
 csrsi mstatus,8
P: .rept 16
 ecall
.endr
.org 0x12100-4
 csrsi mstatus,8
G: .rept 16
 ecall
.endr
