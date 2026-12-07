.section .text
.global _start
_start:
    li sp, 0x20000          # top of the mapped 64 KiB RAM window
    li t4, 32              # work limit
    li s0, 0               # calculation iteration
    li s1, 0               # sum of 1..32
    li s4, 0               # calculation complete
    li t2, 0               # scratch result, checked after interrupts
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
    addi t3, t3, 1        # next character; ISR owns this pointer
    li t0, 0x1357          # ISR changes t0, so it must restore this value
work:
    addi s0, s0, 1
    add s1, s1, s0         # useful work while UART transmits
    add t2, t0, s1
    blt s0, t4, work
    li s4, 1
idle:
    j idle                 # finite test finished; no UART polling
isr:
    addi sp, sp, -8
    sw t0, 0(sp)
    sw t1, 4(sp)
    addi s2, s2, 1
    lbu t0, 0(t3)         # next byte from Flash
    beqz t0, restore       # null terminator: transmission complete
    addi t3, t3, 1
    lui t1, 0x400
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
    .asciz "Hola mundo\n"
