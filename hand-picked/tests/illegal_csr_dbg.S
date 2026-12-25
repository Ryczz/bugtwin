#include "common.h"
main: INIT
 la s6,b1; li t0,0xabcd0; csrw dpc,t0
 LOG t0
b1: LOG s2; li t0,2; bne s2,t0,bad; li t0,1; bne s5,t0,bad
 la s6,b2; li t0,0x5a5a; csrw dscratch0,t0
b2: LOG s2; li t0,2; bne s5,t0,bad
 la s6,unexpected; li s7,0; li t0,1; sw t0,12(s0)
wait: beqz s7,wait
 LOG s9; li t0,0x5a5a; beq s9,t0,bad; DONE 0
bad: DONE 1
#include "end.h"
.org 0x10800
 lui s10,0x40; sw zero,12(s10)
 li s7,1
 csrr s9,dscratch0
 nop; nop
 dret
