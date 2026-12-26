/* the program region is locked with all permissions, then all other memory is locked without execute. A halt must still work. On published CVA6 the chip hangs */
#include "common.h"
main: INIT
 li s7,0; li s9,0; li t0,1; sw t0,0x20(s0)        /* control: debug works before any lock */
w0: beqz s7,w0
 LOG s7; LOG s9; li t0,0x55; bne s9,t0,none
 li t0,-1; csrw pmpaddr1,t0; li t0,(0x80000000>>2)|0x1fff; csrw pmpaddr0,t0; li t0,0x9b9f; csrw pmpcfg0,t0
 csrr t1,pmpcfg0; LOG t1; csrr t1,pmpaddr0; LOG t1
 li s7,0; li s9,0; li t0,1; sw t0,0x20(s0); li t2,3000
w1: bnez s7,ok; addi t2,t2,-1; bnez t2,w1
 LOG s7; DONE 1
ok: LOG s7; LOG s9; li t0,1; bne s7,t0,bad; li t0,0x55; bne s9,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
