#include "common.h"
main: INIT
 li t0,0x8000>>2; csrw pmpaddr0,t0; li t0,0x9000>>2; csrw pmpaddr1,t0
 li t0,0x8f00; csrw pmpcfg0,t0          /* region1 = locked, TOR, RWX */
 csrr t1,pmpcfg0; LOG t1; li t2,0x8f00; bne t1,t2,none
 li t0,0x8800>>2; csrw pmpaddr0,t0      /* try to move the start of the locked range */
 csrr t1,pmpaddr0; LOG t1; li t2,0x8000>>2; bne t1,t2,bad
 li t0,0xa000>>2; csrw pmpaddr1,t0; csrr t1,pmpaddr1; LOG t1; li t2,0x9000>>2; bne t1,t2,bad
 DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
