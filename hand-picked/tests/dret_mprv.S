#include "common.h"
main: INIT
 NEEDUSER
 la s6,back; li s7,0
 li t0,0x1800; csrs mstatus,t0; li t0,0x20000; csrs mstatus,t0   /* MPRV=1, MPP=M */
 csrr t1,mstatus; and t1,t1,t0; beqz t1,none
 li t0,1; sw t0,12(s0)                    /* ask for debug mode */
wait: beqz s7,wait
user: nop; ecall
back: csrr t1,mstatus; LOG s2; LOG t1; li t0,8; bne s2,t0,none; li t0,0x20000; and t1,t1,t0; bnez t1,bad
 DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
.org 0x10800
 lui s10,0x40; sw zero,12(s10)
 li s7,1
 csrr s11,dcsr; andi s11,s11,-4; csrw dcsr,s11   /* return to user mode */
 nop; nop
 dret
