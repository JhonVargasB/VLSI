# Modelo controlado: memoria ideal, mismo periférico UART del sistema FPGA.
.section .text
.global _start,bench_start,bench_finish,wait_start,wait_end,work_start,work_end,isr,isr_body,isr_exit
_start:
 li sp,0x20100
 li s1,0
 li s0,0
 li s3,32
 li s4,0
 li t1,0x400000
 la t0,isr
 csrw mtvec,t0
 # El saludo se transmite antes de la región medida.
 la s5,greeting
hello:
 lbu t0,0(s5)
 beqz t0,hello_done
 sw t0,8(t1)
 li t0,8
 sw t0,16(t1)
 sw zero,16(t1)
hello_wait:
 lw t0,16(t1)
 andi t0,t0,512
 bnez t0,hello_wait
 addi s5,s5,1
 j hello
hello_done:
 # El último flanco TX ya pasó; una IRQ pendiente se drena antes de medir.
 csrsi mstatus,8
 li t0,100
settle:
 addi t0,t0,-1
 bnez t0,settle
 li s4,0
.if IRQ_MODE == 0
 csrci mstatus,8
.else
 nop # Igual número de instrucciones antes de medir; misma fase UART.
.endif
bench_start:
 li t0,72
 sw t0,8(t1)
 li t0,8
 sw t0,16(t1)
 sw zero,16(t1)
.if IRQ_MODE == 0
wait_start:
 lw t0,16(t1)
 andi t0,t0,512
 bnez t0,wait_start
wait_end:
.endif
work_start:
 addi s0,s0,1
 add s1,s1,s0
 blt s0,s3,work_start
work_end:
.if IRQ_MODE == 1
wait_start:
 beqz s4,wait_start
wait_end:
.endif
bench_finish:
 li t0,0x20000
 sw s1,0(t0)
idle:
 j idle
isr:
 addi sp,sp,-4
 sw t0,0(sp)
isr_body:
 li s4,1
isr_exit:
 lw t0,0(sp)
 addi sp,sp,4
 mret
.if IRQ_MODE == 0
 # Exportar ambos límites en los dos binarios.
.endif
.balign 4
greeting: .asciz "Hola mundo\n"
