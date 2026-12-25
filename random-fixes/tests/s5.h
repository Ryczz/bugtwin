#include "common.h"
/* ---- step 5 helpers. Both PMP tests use these ---- */
.macro FAILCODE c          /* our own control failed: result is "could not tell", never FIRES */
 LOG s2; LOG s3; LOG s4; DONE \c
.endm
/* probe_ld: user mode reads the word at a0.  a2=1 allowed, a2=0 refused with the right cause at the right place, else CODE 6 */
.macro PROBES
probe_ld: li a1,0; li s2,0; li s3,0; la s6,2f; li t0,0x1800; csrc mstatus,t0; la t0,1f; csrw mepc,t0; mret
1: lw a1,0(a0)
11: ecall
2: la t1,1b; li t0,5; bne s2,t0,3f; bne s3,t1,probe_odd; li a2,0; j 9f
3: li t0,8; bne s2,t0,probe_odd; la t1,11b; bne s3,t1,probe_odd; li t0,0x73; bne a1,t0,probe_odd; li a2,1
9: la s6,unexpected; ret
/* probe_x: user mode jumps to a0, where an ecall waits. a2=1 it ran, a2=0 refused with the right cause at a0, else CODE 6 */
probe_x: li s2,0; li s3,0; la s6,2f; li t0,0x1800; csrc mstatus,t0; csrw mepc,a0; mret
2: bne s3,a0,probe_odd; li t0,1; bne s2,t0,3f; li a2,0; j 9f
3: li t0,8; bne s2,t0,probe_odd; li a2,1
9: la s6,unexpected; ret
probe_odd: LOG a0; FAILCODE 6
.endm
/* CTL: control, a wrong answer means "could not tell". RULE: the rule itself, a wrong answer sets one bit in s1 */
.macro CTL kind addr want
 la a0,\addr; jal probe_\kind; li t0,\want; bne a2,t0,ctlbad
.endm
.macro RULE kind addr want bit
 la a0,\addr; jal probe_\kind; li t0,\want; beq a2,t0,5f; ori s1,s1,\bit
5:
.endm
