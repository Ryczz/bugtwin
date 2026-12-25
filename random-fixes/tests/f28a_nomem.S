/* Fix 28a. Only instructions that access memory may be refused as a load or store. */
#include "b2.h"
/* run the group at lab. It ends with ecall. A load/store refusal (5 or 7) INSIDE the group is the mistake */
.macro GROUP lab bit
 TRY \lab
 li t0,11; bne s2,t0,1f; la t0,\lab\()_end; bne s3,t0,odd; j 3f
1: li t0,5; beq s2,t0,2f; li t0,7; bne s2,t0,odd
2: LOG s3; la t0,\lab; bltu s3,t0,odd; la t0,\lab\()_end; bgeu s3,t0,odd; BIT \bit
3:
.endm
main: INIT
 la a0,P                     /* set before the region is locked, so that no calculation gives this address afterwards */
 LOCKP
 TRY ld                      /* controls: real accesses are refused, right cause, right place; and the word next to the region is fine */
 WANT 5 ld
 TRY st
 LOG s2; la t0,st; bne s3,t0,ctlbad; li t0,7; beq s2,t0,1f; WANT 5 st   /* CVA6 2024 to mid-2026 call a refused store a refused load (5). A different rule: noted, not judged */
1:
 TRY ok
 WANT 11 ok+4
 GROUP g1 1                  /* branches that are not taken, aimed at the region */
 GROUP g2 2                  /* ordinary instructions working on an address inside the region */
 GROUP g3 4                  /* ordinary instructions whose own number points into the region */
 TRY jp                      /* 8: a jump there is an instruction refusal (1 at P), never a load refusal at the jump */
 li t0,1; beq s2,t0,4f; li t0,5; bne s2,t0,odd; LOG s3; BIT 8     /* there is no load or store on this road, so 5 is wrong wherever it is reported */
4: ENDINGS
.org 0x12000
P: .rept 16
 ecall
.endr
.org 0x12100
/* no-ops behind every probe: the chip of 24 May 2022 also judges the leftover instruction behind a trap, which would spoil the controls */
.macro PAD
 .rept 6
 nop
 .endr
.endm
ld: lw a1,0(a0)
 ecall
 PAD
st: sw a1,0(a0)
 ecall
 PAD
ok: lw a1,64(a0)
 ecall
 PAD
jp: jr a0
 PAD
g1: bne x0,x0,P
 blt x0,x0,P
 bltu x0,x0,P
 bge x0,s0,P                 /* s0 = 0x40000 > 0: not taken */
g1_end: ecall
 PAD
g2: addi a1,a0,0
 add a1,a0,x0
 or a1,a0,a0
 slli a1,a0,0
 csrrs a1,mscratch,a0
 csrrw a1,mscratch,a0
 fence
 fence.i
g2_end: ecall
 PAD
.org 0x12300
g3: addi a1,x0,-0x300        /* pc + number = inside P */
 xori a1,x0,-0x300
 andi a1,a0,-0x300
 slti a1,x0,-0x300
g3_end: ecall
