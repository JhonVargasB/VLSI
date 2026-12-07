.section .text
.global _start

_start:
    li   t0, 0
    li   t1, 5

bucle:
    addi t0, t0, 1
    bne  t0, t1, bucle

fin:
    j fin