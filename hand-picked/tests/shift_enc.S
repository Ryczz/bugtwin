#include "common.h"
.macro BADINS w,n
 la s6,1f
9: .word \w
1: LOG s5; la t0,9b; bne s3,t0,bad; li t1,\n; bne s5,t1,bad
.endm
main: INIT
 BADINS 0x02129293,1     /* slli t0,t0 with bit 25 set */
 BADINS 0x0212d293,2     /* srli with bit 25 set */
 BADINS 0x4212d293,3     /* srai with bit 25 set */
 BADINS 0x04129293,4     /* slli with bit 26 set */
 BADINS 0x0412d293,5
 BADINS 0x4412d293,6
 li t1,2; bne s2,t1,bad; DONE 0
bad: DONE 1
#include "end.h"
