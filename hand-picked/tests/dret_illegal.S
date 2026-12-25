#include "common.h"
main: INIT
 la s6,b1
where: dret
 nop; nop; nop; nop
 DONE 1
b1: LOG s2; LOG s3; li t1,2; bne s2,t1,bad; la t0,where; bne s3,t0,bad; DONE 0
bad: DONE 1
#include "end.h"
