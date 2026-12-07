# Demo independiente: programa y texto en ROM interna; pila en RAM interna.
# ROM: 0x00000000..0x00000FFF. RAM: 0x00010000..0x00010FFF.
# Emite un mensaje una vez y permanece en halt. No utiliza interrupciones.
.equ UART_BASE, 0x00400000
.section .text
.global _start
_start:
    li   sp, 0x00011000       # Tope exclusivo de RAM; pila crece hacia abajo.
    la   a0, message
    call putstring
halt:
    j    halt

putstring:
    addi sp, sp, -16          # Marco alineado a 16 bytes.
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    mv   s0, a0               # Conserva el puntero durante call putchar.
next_char:
    lbu  a0, 0(s0)
    beqz a0, string_done
    call putchar
    addi s0, s0, 1
    j    next_char
string_done:
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

putchar:
    li   t0, UART_BASE
    sw   a0, 8(t0)            # Registro DATA de UART.
    li   t1, 8
    sw   t1, 16(t0)           # tx_wr = 1.
    sw   zero, 16(t0)         # tx_wr = 0.
wait_tx:
    lw   t2, 16(t0)
    andi t2, t2, 0x200        # Bit 9: tx_busy.
    bnez t2, wait_tx
    ret

.section .rodata
message:
    .asciz "Hello World - memoria interna\n"
