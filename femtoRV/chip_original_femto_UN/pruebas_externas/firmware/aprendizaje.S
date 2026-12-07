.section .text
.global _start
_start:
    li   t0, 10
    addi t1, t0, 3
    add  t2, t0, t1
fin:
    j    fin
