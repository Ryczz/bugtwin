/* control: the debug area is locked. An ordinary program must still be refused */
#include "common.h"
main: INIT
 li t0,0x1ff; csrw pmpaddr0,t0; li t0,0x98; csrw pmpcfg0,t0
 la s6,2f; lw s8,0x700(zero); nop; nop
2: LOG s2; li t0,5; beq s2,t0,3f; DONE 1
3: DONE 0
unexpected0: DONE 1
none: DONE 2
#include "end.h"
