#include "common.h"
main: INIT
 li t0,0x1800; csrc mstatus,t0; csrr t1,mstatus; LOG t1; and t1,t1,t0; bnez t1,none   /* no user mode */
 csrr t4,misa; srli t4,t4,18; andi t4,t4,1; LOG t4; bnez t4,skip      /* supervisor mode exists: value 01 is legal */
 csrs mstatus,t0; li t2,0x1000; csrc mstatus,t2; csrr t1,mstatus; and t1,t1,t0; LOG t1; li t3,0x800; beq t1,t3,bad
skip:
 csrs mstatus,t0; li t2,0x800;  csrc mstatus,t2; csrr t1,mstatus; and t1,t1,t0; LOG t1; li t3,0x1000; beq t1,t3,bad
 DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
