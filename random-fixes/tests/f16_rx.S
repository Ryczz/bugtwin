/* Fix 16. pmpcfg bit 0 is Read and bit 2 is eXecute. Uses one 64-byte NAPOT range, never TOR, never an odd boundary. */
#include "s5.h"
.macro PERM p
 li t0,0x1f000018+\p; csrw pmpcfg0,t0
.endm
main: INIT
 NEEDUSER
 li s1,0; la t0,P; srli t0,t0,2; ori t0,t0,7; csrw pmpaddr0,t0
 PERM 7
 csrr t1,pmpcfg0; LOG t1; bne t1,t0,none
 CTL ld P 1                 /* control: everything allowed */
 CTL x P 1
 PERM 0
 CTL ld P 0                 /* control: nothing allowed, and only inside the range */
 CTL x P 0
 CTL ld P+64 1
 CTL x P-64 1
 PERM 1                     /* read only */
 RULE ld P 1 1
 RULE x P 0 2
 PERM 4                     /* execute only */
 RULE ld P 0 4
 RULE x P 1 8
 LOG s1; bnez s1,bad; DONE 0
bad: DONE 1
none: DONE 2
ctlbad: LOG a0; LOG a2; FAILCODE 7
 PROBES
#include "end.h"
.org 0x12000-64   /* code may run here on every design and setting */
.rept 16
 ecall
.endr
P: .rept 20
 ecall
.endr
