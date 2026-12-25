#include "common.h"
main: INIT
 NEEDUSER
 la s6,back; li t0,0x20000; csrs mstatus,t0; csrr t1,mstatus; LOG t1; and t1,t1,t0; beqz t1,none
 TOUSER user
user: ecall
back: csrr t1,mstatus; LOG s2; LOG t1; li t0,8; bne s2,t0,none; li t0,0x20000; and t1,t1,t0; bnez t1,bad
 DONE 0
bad: DONE 1
none: li t0,0x20000; csrc mstatus,t0; DONE 2
#include "end.h"
