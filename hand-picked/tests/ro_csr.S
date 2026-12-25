#include "common.h"
main: INIT
 li t0,1; la s6,b1; csrw mhartid,t0
b1: LOG s5; li t1,1; bne s5,t1,bad; la s6,b2; csrw mvendorid,t0
b2: LOG s5; li t1,2; bne s5,t1,bad; la s6,b3; csrw marchid,t0
b3: LOG s5; li t1,3; bne s5,t1,bad; la s6,b4; csrs mimpid,t0
b4: LOG s5; li t1,4; bne s5,t1,bad; li t1,2; bne s2,t1,bad; DONE 0
bad: DONE 1
#include "end.h"
