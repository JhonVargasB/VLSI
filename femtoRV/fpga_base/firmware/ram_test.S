# Standalone destructive SRAM diagnostic executed by Femto, without stack/IRQ.
# 8192 words = 32768 bytes. Override RAM_TEST_WORDS only for short simulation.
.ifndef RAM_TEST_WORDS
.equ RAM_TEST_WORDS, 8192
.endif
.equ RAM_BASE, 0x00010000
.equ UART, 0x00400000
.section .text
.global _start
_start:
    li s0, RAM_BASE
    li s1, RAM_TEST_WORDS*4
    add s1, s0, s1
    li s2, 0xa55a3cc3
    li s3, 0
    la s4, start_message
    jal ra, print
pattern_start:
    mv t0, s0
write_loop:
    xor t1, t0, s2
    sw t1, 0(t0)
    addi t0, t0, 4
    bltu t0, s1, write_loop
    mv t0, s0
read_loop:
    xor t1, t0, s2
    lw t2, 0(t0)
    bne t1, t2, fail
    addi t0, t0, 4
    bltu t0, s1, read_loop
    bnez s3, pass
    li s3, 1
    not s2, s2
    la s4, pattern_message
    jal ra, print
    j pattern_start
pass:
    li s4, 1
    # s4 is the display status register; use a0 as string cursor now.
    la a0, pass_message
    j terminal_message
fail:
    li s4, 2
    mv s1, t0
    la a0, fail_message
terminal_message:
    mv s5, a0
terminal_next:
    lbu a0, 0(s5)
    beqz a0, halt
    jal ra, putchar
    addi s5, s5, 1
    j terminal_next
halt:
    j halt
# Only called before PASS/FAIL, with no nested calls.
print:
    lbu a0, 0(s4)
    beqz a0, print_done
    li t3, UART
wait_banner:
    lw t4, 16(t3)
    andi t4, t4, 512
    bnez t4, wait_banner
    sw a0, 8(t3)
    li t4, 8
    sw t4, 16(t3)
    sw zero, 16(t3)
    addi s4, s4, 1
    j print
print_done:
    ret
putchar:
    li t3, UART
wait_tx:
    lw t4, 16(t3)
    andi t4, t4, 512
    bnez t4, wait_tx
    sw a0, 8(t3)
    li t4, 8
    sw t4, 16(t3)
    sw zero, 16(t3)
    ret
.section .rodata
start_message: .asciz "Hola mundo\nRAM ASM START\n"
pattern_message: .asciz "RAM ASM A OK\n"
pass_message: .asciz "RAM ASM PASS\n"
fail_message: .asciz "RAM ASM FAIL\n"
