# Firmware externo de prueba RV32I, sin CSR y sin usar pila/RAM.
# No forma parte del RTL congelado. No contiene NOP de compensación del reset.
.section .text
.global _start
_start:
    li   t0, 10
    addi t1, t0, 3
    add  t2, t0, t1
    lui  s0, 0x400           # Base UART: 0x00400000.
    la   t3, mensaje
siguiente:
    lbu  a0, 0(t3)
    beqz a0, fin
esperar:
    lw   t4, 16(s0)
    andi t4, t4, 0x200
    bnez t4, esperar
    sw   a0, 8(s0)          # DATA.
    li   t4, 8
    sw   t4, 16(s0)         # tx_wr = 1.
    sw   zero, 16(s0)       # tx_wr = 0.
    addi t3, t3, 1
    j    siguiente
fin:
    j    fin
.section .rodata
mensaje:
    .asciz "Hello World - chip original\n"
