# Calculator derived from firmware/asm/calculator.S.
# ASCII protocol: decimal operand, + - * /, decimal operand, LF.
# Each operand has 1..4 digits. Echo of each byte grants the next byte.
# RX/TX use interrupts; the main program waits on RAM flags, not UART status.
.equ UART,       0x00400000
.equ MAILBOX,    0x00410000
.equ RX_BYTE,    0
.equ RX_READY,   4
.equ TX_READY,   8
.equ DEC_BUFFER, 0x00410020
.section .text
.global _start
_start:
    # Verify the independent external SRAM window before using internal stack.
    li t0, 0x00020000
    li t1, 0x13579bdf
    sw t1, 0(t0)
    lw t2, 0(t0)
    bne t1, t2, external_ram_fail
    li sp, 0x10080
    li gp, MAILBOX
    sw zero, RX_READY(gp)
    sw zero, RX_BYTE(gp)
    li t0, 1
    sw t0, TX_READY(gp)
    li s2, 0                  # cumulative IRQ counter for debug
    li s4, 0                  # debug: 0=waiting, 1=result, 2=error
    la t0, isr
    csrw mtvec, t0
    csrsi mstatus, 8
    la a0, banner
    call putstring
new_line:
    li s0, 0                  # left operand
    li s1, 0                  # right operand, then displayed result
    li s3, 0                  # operator
    li s5, 0                  # left digit count
    li s6, 0                  # right digit count
    li s7, 0                  # invalid expression flag
read_character:
    call getchar
    mv s8, a0
    call putchar              # receiver acknowledged before echo is sent
    mv a0, s8
    li t0, 10
    beq a0, t0, evaluate
    li t0, 13
    beq a0, t0, read_character
    li t0, 32
    beq a0, t0, read_character
    li s4, 0
    addi t0, a0, -48
    li t1, 10
    bltu t0, t1, digit
    bnez s3, invalid
    beqz s5, invalid
    li t0, 43
    beq a0, t0, operator
    li t0, 45
    beq a0, t0, operator
    li t0, 42
    beq a0, t0, operator
    li t0, 47
    bne a0, t0, invalid
operator:
    mv s3, a0
    j read_character
digit:
    li t1, 4
    bnez s3, right_digit
    bgeu s5, t1, invalid
    slli t1, s0, 3
    slli t2, s0, 1
    add s0, t1, t2
    add s0, s0, t0
    addi s5, s5, 1
    j read_character
right_digit:
    bgeu s6, t1, invalid
    slli t1, s1, 3
    slli t2, s1, 1
    add s1, t1, t2
    add s1, s1, t0
    addi s6, s6, 1
    j read_character
invalid:
    li s7, 1
    j read_character
evaluate:
    bnez s7, format_error
    beqz s5, format_error
    beqz s6, format_error
    li t0, 43
    beq s3, t0, addition
    li t0, 45
    beq s3, t0, subtraction
    li t0, 42
    beq s3, t0, multiplication
    beqz s1, division_error
    mv a0, s0
    mv a1, s1
    call udivmod
    mv s1, a0
    j result
addition:
    add s1, s0, s1
    j result
subtraction:
    sub s1, s0, s1
    j result
multiplication:
    mv t0, s0
    mv t1, s1
    li s1, 0
multiply_bit:
    beqz t1, result
    andi t2, t1, 1
    beqz t2, multiply_next
    add s1, s1, t0
multiply_next:
    slli t0, t0, 1
    srli t1, t1, 1
    j multiply_bit
result:
    li s4, 1
    la a0, result_prefix
    call putstring
    mv a0, s1
    call print_decimal
    la a0, prompt
    call putstring
    j new_line
format_error:
    li s4, 2
    la a0, bad_format
    j report_error
division_error:
    li s4, 2
    la a0, divide_zero
report_error:
    call putstring
    la a0, prompt
    call putstring
    j new_line

# Shared flags are single-word accesses. Host must wait for each character echo.
getchar:
    lw t0, RX_READY(gp)
    beqz t0, getchar
    lw a0, RX_BYTE(gp)
    sw zero, RX_READY(gp)
    ret
putchar:
    lw t0, TX_READY(gp)
    beqz t0, putchar
    csrci mstatus, 8           # atomic TX request vs ISR's CTRL writes
    sw zero, TX_READY(gp)
    li t0, UART
    sw a0, 8(t0)
    li t1, 8
    sw t1, 16(t0)
    sw zero, 16(t0)
    csrsi mstatus, 8
    ret
putstring:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s9, 4(sp)
    mv s9, a0
string_next:
    lbu a0, 0(s9)
    beqz a0, string_done
    call putchar
    addi s9, s9, 1
    j string_next
string_done:
    lw s9, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 16
    ret

# Unsigned software division: quotient a0, remainder a1, divisor must be nonzero.
udivmod:
    mv t0, a0
    mv t1, a1
    li t2, 0
    li t3, 0
    li t4, 32
divide_bit:
    srli t5, t0, 31
    slli t0, t0, 1
    slli t3, t3, 1
    or t3, t3, t5
    slli t2, t2, 1
    bltu t3, t1, divide_next
    sub t3, t3, t1
    ori t2, t2, 1
divide_next:
    addi t4, t4, -1
    bnez t4, divide_bit
    mv a0, t2
    mv a1, t3
    ret
print_decimal:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s9, 4(sp)
    sw s10, 8(sp)
    mv s9, a0
    bgez s9, decimal_positive
    li a0, 45
    call putchar
    sub s9, zero, s9
decimal_positive:
    li s10, DEC_BUFFER
decimal_convert:
    mv a0, s9
    li a1, 10
    call udivmod
    mv s9, a0
    addi a1, a1, 48
    sw a1, 0(s10)
    addi s10, s10, 4
    bnez s9, decimal_convert
decimal_emit:
    addi s10, s10, -4
    lw a0, 0(s10)
    call putchar
    li t0, DEC_BUFFER
    bne s10, t0, decimal_emit
    lw s10, 8(sp)
    lw s9, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 16
    ret

# RX and TX may be pending together. Preserve all registers modified here,
# except s2, intentionally reserved as the IRQ counter.
isr:
    addi sp, sp, -16
    sw t0, 0(sp)
    sw t1, 4(sp)
    sw t2, 8(sp)
    sw t3, 12(sp)
    addi s2, s2, 1
    li t0, UART
    lw t1, 16(t0)
    andi t2, t1, 256
    beqz t2, check_tx
    lw t2, 8(t0)
    sw t2, RX_BYTE(gp)
    li t3, 1
    sw t3, RX_READY(gp)
    sw t3, 16(t0)             # RX_ACK high
    sw zero, 16(t0)           # RX_ACK low; rearm receiver
check_tx:
    andi t2, t1, 512
    bnez t2, isr_done
    li t2, 1
    sw t2, TX_READY(gp)
isr_done:
    lw t3, 12(sp)
    lw t2, 8(sp)
    lw t1, 4(sp)
    lw t0, 0(sp)
    addi sp, sp, 16
    mret
.section .rodata
banner:        .asciz "Hola mundo\nCALC V4 SPI IRQ\n0..9999: + - * / (entera)\n> "
result_prefix: .asciz "= "
prompt:        .asciz "\n> "
bad_format:    .asciz "ERR formato"
divide_zero:   .asciz "ERR division por cero"

.section .text
external_ram_fail:
    j external_ram_fail
