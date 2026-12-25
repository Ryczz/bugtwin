/* Fix 28b. When a fetch is refused, mepc must hold the address of the refused instruction, however the program got there. */
#include "b2.h"
/* cause 1 with a wrong mepc is the mistake. Another cause means this road is blocked by something else: noted in s7 */
.macro ROAD bit
 LOG s2; LOG s3; li t0,1; beq s2,t0,1f; ori s7,s7,\bit; j 2f
1: la t0,P; beq s3,t0,2f; BIT \bit
2:
.endm
main: INIT
 LOCKP
 li s7,0; la a0,P
.macro VIAMRET addr
 li t0,0x1880; csrs mstatus,t0; la t0,\addr; csrw mepc,t0; li s2,0; li s3,0; la s6,8f; mret
8: la s6,unexpected; csrci mstatus,8
.endm
 TRY G                      /* controls: the same four roads to a good place where an ecall waits */
 WANT 11 G
 VIAMRET G
 WANT 11 G
 TRY G-4
 WANT 11 G
 TRY GB
 WANT 11 G
 TRY ld                     /* control: a refused load reports its own address */
 WANT 5 ld
 TRY P                      /* 1 jump, 2 return from trap, 4 running into it, 8 taken branch */
 ROAD 1
 VIAMRET P
 ROAD 2
 TRY P-4
 ROAD 4
 TRY PB
 ROAD 8
 LOG s7; bnez s1,bad; bnez s7,odd
 ENDINGS
.org 0x12000-4
 nop
P: .rept 16
 ecall
.endr
.org 0x12100-4
 nop
G: .rept 4
 ecall
.endr
.org 0x12200
ld: lw a1,0(a0)
 ecall
PB: beq x0,x0,P
 ecall
GB: beq x0,x0,G
 ecall
