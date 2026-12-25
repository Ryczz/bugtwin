/* Part 22, how bad is it? The trap handler simply returns to the refused address, 200 times. The interrupt is waiting and enabled after each return.
   LOG = how many refusals were handled before the interrupt was taken (0xc8 = never, in 200 tries). */
#include "b2.h"
main: INIT
 LOCKP
 RAISEIRQ
 li t0,8; csrw mie,t0; li s8,0
 li t0,0x1880; csrs mstatus,t0; csrci mstatus,8; la t0,P; csrw mepc,t0
again: li s2,0; la s6,8f; mret
8: li t0,0x80000003; beq s2,t0,taken; li t0,1; bne s2,t0,odd; addi s8,s8,1; li t0,200; blt s8,t0,again
 LOG s8; DONE 1
taken: LOG s8; DONE 0
ENDINGS
.org 0x12000
P: .rept 16
 ecall
.endr
