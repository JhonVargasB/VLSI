# Verifica cargas/extensiones y escrituras parciales sin alterar bytes vecinos.
.section .text
.global _start
_start:
    li gp, 0x00400000
    li t0, 0x00010000
    li t1, 0x11223344
    sw t1, 0(t0)
    li t1, 0xDEADBEEF
    sw t1, 4(t0)
    li t1, 0xAA
    sb t1, 1(t0)
    lw a0, 0(t0)              # 0x1122AA44
    sw a0, 8(gp)
    li t1, 0xBEEF
    sh t1, 2(t0)
    lw a0, 0(t0)              # 0xBEEFAA44
    sw a0, 8(gp)
    lb a0, 1(t0)              # 0xFFFFFFAA
    sw a0, 8(gp)
    lbu a0, 1(t0)             # 0x000000AA
    sw a0, 8(gp)
    lh a0, 2(t0)              # 0xFFFFBEEF
    sw a0, 8(gp)
    lhu a0, 2(t0)             # 0x0000BEEF
    sw a0, 8(gp)
    lw a0, 4(t0)              # Vecino debe seguir en 0xDEADBEEF.
    sw a0, 8(gp)
    li t3, 0x00010FFC
    li t1, 0x87654321
    sw t1, 0(t3)
    lw a0, 0(t3)              # Última palabra de RAM.
    sw a0, 8(gp)
    addi zero, zero, 123
    addi a0, zero, 0          # x0 debe seguir en cero.
    sw a0, 8(gp)
    la t2, constant
    lw a0, 0(t2)              # Constante de programa: 0x76543210.
    sw a0, 8(gp)
done:
    j done
.section .rodata
.balign 4
constant:
    .word 0x76543210
