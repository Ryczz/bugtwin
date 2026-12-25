#include "common.h"
main: INIT
 /* control: a normal compressed instruction runs */
 la s6,none; li s7,0
 .half 0x4b85            /* c.li s7,1 */
 .half 0x0001            /* c.nop */
 li t0,1; bne s7,t0,none
 la s6,b1; li s2,0
where: .half 0x8002            /* reserved: c.jr x0 (jump to address zero) */
 .half 0x0001
 nop
 DONE 1
b1: LOG s2; LOG s3; li t0,2; bne s2,t0,bad; la t0,where; bne s3,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
