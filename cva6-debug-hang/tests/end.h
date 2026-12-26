unexpected: LOG s2; LOG s3; DONE 9

hex: li a5,8
9: srli a4,a7,28; slli a7,a7,4; li a3,10; blt a4,a3,8f; addi a4,a4,39
8: addi a4,a4,48; sw a4,0(s0); addi a5,a5,-1; bnez a5,9b; li a4,32; sw a4,0(s0); jr a6
.balign 64
.globl tohost
tohost: .dword 0
