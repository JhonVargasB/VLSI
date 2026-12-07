# Ejemplo para CPU lento y displays. No espera al transmisor UART.
# t0 y a0 cuentan; t1 conserva A5A5; t2 apunta a RAM 0x10004.
.section .text
.global _start
_start:
    li sp, 0x11000
    li t0, 0
    li t1, 0xa5a5
    li t2, 0x10004
    li a0, 0
loop:
    call update
    j loop
update:
    addi t0, t0, 1
    sw t0, 0(t2)
    lw a0, 0(t2)
    ret
