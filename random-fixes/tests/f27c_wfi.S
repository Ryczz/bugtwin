/* Fix 27c. A sleep instruction (wfi) that may not be executed must not put the chip to sleep.
   The bench raises an interrupt 700 clocks later. If it is already waiting when the refusal arrives, the chip slept. Interrupts stay masked. */
#include "b2.h"
main: INIT
 LOCKP
 li t0,8; csrw mie,t0
.macro ARM
 li t0,700; sw t0,0x10(s0)
.endm
.macro SLEPT r                /* first thing after the trap */
 csrr \r,mip; andi \r,\r,8
.endm
.macro NEXT                   /* wait for the interrupt (proves the timer works), then clear it */
1: csrr t1,mip; andi t1,t1,8; beqz t1,1b
 CLEARIRQ
.endm
 ARM
 TRY G                      /* control: an allowed wfi does sleep until the interrupt. If not, wfi is a no-op here */
 SLEPT s7
 WANT 11 G+4
 beqz s7,nosleep; CLEARIRQ
 ARM
 TRY P+4                    /* control: an ordinary refused instruction is reported long before the interrupt */
 SLEPT s7
 WANT 1 P+4
 bnez s7,ctlbad; NEXT
 ARM
 TRY P                      /* 1: jump to a refused wfi */
 SLEPT s7
 li t0,1; bne s2,t0,odd; la s8,P; LOG s3; beqz s7,1f; BIT 1; j 2f
1: bne s3,s8,odd; NEXT
2: CLEARIRQ
 ARM
 TRY P-4                    /* 2: run into it */
 SLEPT s7
 li t0,1; bne s2,t0,odd; LOG s3; beqz s7,1f; BIT 2; j 2f
1: bne s3,s8,odd; NEXT
2: CLEARIRQ
 ENDINGS
nosleep: li t0,0x0; LOG t0; DONE 2
.org 0x12000-4
 nop
P: wfi
 ecall
.org 0x12100
G: wfi
 ecall
