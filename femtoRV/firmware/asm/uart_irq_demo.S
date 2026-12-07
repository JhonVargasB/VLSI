.section .text
.global _start
_start:
    li sp, 0x20000          # top of the mapped 64 KiB RAM window
    li s2, 0               # common interrupt counter
    la t0, isr
    csrw mtvec, t0
    csrsi mstatus, 8
    lui t1, 0x400
    la t3, message
    lbu t0, 0(t3)
    sw t0, 8(t1)
    li t0, 8
    sw t0, 16(t1)
    sw zero, 16(t1)
idle:
    j idle                 # no polling of tx_busy
isr:
    addi sp, sp, -8
    sw t0, 0(sp)
    sw t1, 4(sp)
    addi s2, s2, 1
    li t0, 1
    bne s2, t0, restore
    lui t1, 0x400
    lbu t0, 1(t3)
    sw t0, 8(t1)
    li t0, 8
    sw t0, 16(t1)
    sw zero, 16(t1)
restore:
    lw t1, 4(sp)
    lw t0, 0(sp)
    addi sp, sp, 8
    mret
.section .rodata
message:
    .asciz "HI"
