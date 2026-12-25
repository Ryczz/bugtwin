#include "common.h"
main: INIT
 /* control: a locked no-permission word is refused when given plenty of time */
 li t0,0x8000; li t1,0x00000013; sw t1,0(t0); li t1,0x00008067; sw t1,4(t0); fence.i
 srli t1,t0,2; csrw pmpaddr1,t1; li t1,0x9800; csrw pmpcfg0,t1; nop; nop; nop; nop; nop; nop
 la s6,1f; la ra,none; jr t0
1: li t0,1; LOG s2; bne s2,t0,none
 /* real test: protect the very next instruction */
 la t0,target; srli t0,t0,2; csrw pmpaddr0,t0
 la s6,after; li t1,0x9898; li s7,0; li s2,0; j go
.balign 32
 nop
go: csrw pmpcfg0,t1
target: li s7,1
 li s8,1
after: LOG s7; LOG s2; LOG s3; csrr t2,pmpcfg0; LOG t2; li t3,0x9898; bne t2,t3,none
 bnez s7,bad; li t0,1; bne s2,t0,bad; DONE 0
bad: DONE 1
none: DONE 2
#include "end.h"
