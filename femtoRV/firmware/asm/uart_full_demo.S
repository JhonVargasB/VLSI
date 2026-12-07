.section .text
.global _start
_start:
    lui   t1, 0x400     ## load upper(20 bits)
    lui   t1, 0x400
    li    sp, 0x10030     

    la    t0, isr           #  load addr 
    csrw  mtvec, t0         # mtvec <-t0 (contiene a isr)
    li    s2, 0             # contador de interrupciones
    csrsi mstatus, 8        # MIE = 1: habilita las interrupciones

    addi  t1, t1, 8          # t1 = 0x00400008  (UART registro de datos)
    lui   t2, 0x400
    addi  t2, t2, 16         # t2 = 0x00400010  (UART registro de control/estado)

	la   a0, command
	call putstring

	la   a0, operator
	call putstring

	la   a0, result
	call putstring

j    _start


## Inicio de la rutina de interrupcion
isr:
    addi  s2, s2, 1         # una interrupción más
    mret                    #retorno de una interrupcion

	## Inicio de subrutina que envia texto
putstring:
	addi sp,sp,-4   # save ra on the stack
	sw ra,0(sp)     # Guardar el retorno a quien llamó a putstring
	sw ra,0(sp)     # (need to do that for functions that call functions)
	mv t2, a0       # t2 ← a0
.L1:    
	lbu a0,0(t2)  #Lee la direccion t2(su contenido), y la copia a a0
	beqz a0,.L2   ## a0 = 0 => saltar a .L2
	call putchar    ##ENVIA LOS 8 BITS INFERIORES DE A0
	addi t2,t2,1	
	j .L1
.L2:    
    lw ra,0(sp)  # restore ra
	addi sp,sp,4 # restore sp
	ret	


.section .rodata

## incio de cada texto
command:
	.asciz "Hello World\n"
operator:
	.asciz "Op\n"
result:
	.asciz "R=\n"

