/* Fix 10. With an 8-byte protection grain, bit 0 of pmpaddr must not move either end of a TOR range.
   Entry 1 refuses everything in its range, entry 3 allows everything else. No use of separate R and X bits. */
#include "s5.h"
main: INIT
 NEEDUSER
 li s1,0; li t0,0x1f000000; csrw pmpcfg0,t0
 li t0,0x1f000800; csrw pmpcfg0,t0; csrr t1,pmpcfg0; LOG t1; bne t1,t0,none                    /* TOR missing? */
 li t0,-1; csrw pmpaddr0,t0; csrr t1,pmpaddr0; LOG t1; andi t1,t1,3; li t0,2; bne t1,t0,none   /* only an 8-byte grain reads ..10 */
 /* control: exact ends T .. T+8 */
 la t0,T; srli t0,t0,2; csrw pmpaddr0,t0; la t0,T+8; srli t0,t0,2; csrw pmpaddr1,t0
 CTL ld T-4 1
 CTL ld T 0
 CTL ld T+4 0
 CTL ld T+8 1
 CTL x T-64 1
 CTL x T 0
 CTL x T+8 1
 /* rule, top end: T+12 has bit 0 set, so the top must stay T+8 */
 la t0,T+12; srli t0,t0,2; csrw pmpaddr1,t0
 CTL ld T 0
 CTL ld T+12 1
 RULE ld T+8 1 1
 RULE x T+8 1 2
 /* rule, bottom end: T+4 has bit 0 set, so the bottom must stay T */
 la t0,T+8; srli t0,t0,2; csrw pmpaddr1,t0; la t0,T+4; srli t0,t0,2; csrw pmpaddr0,t0
 CTL ld T+4 0
 CTL ld T-4 1
 RULE ld T 0 4
 RULE x T 0 8
 LOG s1; bnez s1,bad; DONE 0
bad: DONE 1
none: DONE 2
ctlbad: LOG a0; LOG a2; FAILCODE 7
 PROBES
#include "end.h"
.org 0x12000      /* code may run here on every design and setting */
.rept 32
 ecall
.endr
T: .rept 8
 ecall
.endr
