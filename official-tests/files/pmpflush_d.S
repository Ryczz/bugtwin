#include "common.h"
main: INIT
 li s9,0x80008000; li t0,0x1234567; sw t0,0(s9); sw t0,64(s9)
 /* control: a protected word is refused when given plenty of time */
 addi t1,s9,64; srli t1,t1,2; csrw pmpaddr1,t1; li t1,0x9800; csrw pmpcfg0,t1; nop; nop; nop; nop; nop; nop
 la s6,1f; lw s8,64(s9); nop; nop; nop; nop; j none
1: li t0,5; LOG s2; bne s2,t0,none
 srli t0,s9,2; csrw pmpaddr0,t0
 la s6,after; li t1,0x9898; li s7,0; li s2,0; j go
.balign 32
go: csrw pmpcfg0,t1
 lw s7,0(s9)
 nop; nop; nop; nop
after: LOG s7; LOG s2; csrr t2,pmpcfg0; LOG t2; li t3,0x9898; bne t2,t3,none
 bnez s7,bad; li t0,5; bne s2,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
