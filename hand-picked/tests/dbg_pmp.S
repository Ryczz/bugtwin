#include "common.h"
main: INIT
 li s7,0; li s9,0; li t0,0x55; li t1,0x10f00; sw t0,0(t1)
 li t0,1; sw t0,12(s0)                    /* control: debug read works before any lock */
w0: beqz s7,w0
 LOG s9; li t0,0x55; bne s9,t0,none
 li t0,0x10f00>>2; csrw pmpaddr0,t0; li t0,0x98; csrw pmpcfg0,t0  /* locked, no permission */
 la s6,chk; li s8,0; li t1,0x10f00; lw s8,0(t1)     /* normal mode: must fault */
 nop; nop
chk: LOG s2; li t0,5; bne s2,t0,none
 la s6,unexpected; li s7,0; li s9,0; li t0,1; sw t0,12(s0)
w1: beqz s7,w1
 LOG s9; li t0,0x55; bne s9,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
.org 0x10800
 lui s10,0x40; sw zero,12(s10)
 li s9,0
 lui s11,0x11; lw s9,-256(s11)            /* 0x10f00 */
 nop; nop
 li s7,1
 nop; nop
 dret
.org 0x10900
 li s7,1
 dret                                     /* exception inside debug mode lands here */
