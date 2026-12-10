.section .text
.global _start, bench_start, bench_end
_start:
 li s0,0x20000
 li t0,17
 li t1,5
bench_start:
 .rept 32
 add t2,t0,t1
 sub a0,t0,t1
 add a1,t2,a0
 xor a2,t0,t1
 .endr
bench_end:
 sw t2,0(s0)
 sw a0,4(s0)
 sw a1,8(s0)
 sw a2,12(s0)
 addi zero,t0,99
 add a3,zero,t1
 sw a3,16(s0)
 lui zero,0xabcde
 add a3,t0,zero
 sw a3,20(s0)
 add zero,t0,t1
 add a4,t0,t0
 sw a4,24(s0)
 lw zero,0(s0)
 lw t3,0(s0)
 addi t3,t3,1
 sw t3,28(s0)
 addi t0,t0,1
 add t0,t0,t1
 sw t0,32(s0)
 beq t0,t1,fail
 bne t0,t0,fail
 call function
 sw a0,36(s0)
 add a0,zero,zero
 sw a0,40(s0)
 li t0,0x600d
 sw t0,252(s0)
halt: j halt
function:
 li a0,77
 ret
fail:
 li t0,0xbad
 sw t0,252(s0)
 j halt
