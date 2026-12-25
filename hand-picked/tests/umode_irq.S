#include "common.h"
main: INIT
 NEEDUSER
 csrci mstatus,8; li t0,8; csrw mie,t0
 /* control: with MIE=1 in machine mode the same interrupt is taken */
 la s6,1f; li t0,1; sw t0,8(s0); nop; nop; nop; nop; nop; nop; csrr t1,mip; LOG t1; andi t1,t1,8; beqz t1,none
 li s2,0; csrsi mstatus,8; nop; nop; nop; nop; nop; nop; nop; nop; j none
1: li t0,0x80000003; bne s2,t0,none
 csrci mstatus,8; li t0,0x80; csrc mstatus,t0        /* MIE=0, MPIE=0 */
 la s6,back; TOUSER user
user: nop; nop; nop; nop; nop; nop; nop; nop; ecall
back: LOG s2; li t0,0x80000003; bne s2,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
