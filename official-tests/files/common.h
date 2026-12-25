#define MMIO 0x10000000
#define PRV_M 3
.option norvc
.option norelax
.globl _start
.section .text
.org 0
_start: j main
.org 0x100
vec: .rept 32
 j trap
.endr
trap: csrr s2,mcause; csrr s3,mepc; csrr s4,mtval; addi s5,s5,1; jr s6
.macro INIT
 lui s0,(MMIO>>12); li s5,0; la t0,vec; ori t0,t0,1; csrw mtvec,t0; la s6,unexpected
.endm
.macro LOG r
 mv a7,\r; jal a6,hex
.endm
.macro DONE v
 li t0,'0'+\v; sw t0,0(s0); li t0,1+2*\v; la t3,tohost; sw t0,0(t3); 1: j 1b
.endm
.macro OPENPMP        /* last region: everything RWX for user mode, unlocked */
 li t0,-1; csrw pmpaddr3,t0; li t0,0x1f; slli t0,t0,24; csrw pmpcfg0,t0
.endm
.macro TOUSER lab     /* drop to user mode at lab */
 li t0,0x1800; csrc mstatus,t0; la t0,\lab; csrw mepc,t0; mret
.endm

.macro NEEDUSER          /* stop with "feature missing" unless user mode exists and really runs */
 li t0,0x1800; csrc mstatus,t0; csrr t1,mstatus; and t1,t1,t0; bnez t1,none
 OPENPMP
 la s6,8f; TOUSER 7f
7: nop; ecall
8: li t0,8; bne s2,t0,none
.endm
