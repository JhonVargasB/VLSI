# Calculadora UART con interrupciones RX/TX

Variante para RZ301 / EP4CE10E22C8. CPU y UART a 22,5 MHz; instrucciones y constantes en Flash externa W25Q128FV, pila y buzón de recepción en 4 KiB de RAM interna. No necesita RAM SPI externa.

Se conserva la calculadora anterior en `firmware/calculator_original.S`. Esa versión leía dos dígitos mediante `getchar` con polling y llamaba a multiplicación independientemente del operador recibido. La nueva versión conserva el flujo de lectura, eco y cálculo, e implementa suma, resta, multiplicación y división entera en RV32I.

## Programa

[calculator_uart_irq.S](firmware/calculator_uart_irq.S) acepta una expresión ASCII terminada en LF, por ejemplo `12+3\n`. Cada operando tiene entre uno y cuatro dígitos, de 0 a 9999. Admite espacios, resta con resultado negativo, producto de hasta 99980001 y división entera truncada. No acepta operandos negativos ni encadenar operadores. Un formato incorrecto o división por cero devuelve error y permite introducir otra operación.

El primer mensaje es:

```text
CALC UART IRQ
0..9999: + - * / (entera)
>
```

El motor `uart0` recibe el byte; `peripheral_uart_rx_tx_irq` genera un pulso cuando sube `rx_avail` o baja `tx_busy`. Su salida se combina por OR con la petición externa. La ISR lee el estado, copia el byte a RAM y activa/desactiva `rx_ack`. Si TX está libre, actualiza la bandera TX_READY. Preserva t0..t3 y usa s2 como contador de IRQ. El programa principal espera banderas en RAM; no consulta continuamente el estado UART. La petición TX se realiza con MIE temporalmente deshabilitado para impedir interferencias con las escrituras CTRL de la ISR.

Hay un solo byte de recepción, sin FIFO. **El emisor debe esperar el eco de cada carácter antes de enviar el siguiente.** El eco se produce después de que la ISR haya leído y confirmado ese byte. Pegar una línea completa de golpe desde un terminal sin este protocolo puede perder caracteres con el CPU ejecutando desde Flash. El cliente de la Pico implementa automáticamente esta espera. No se garantiza la conservación de múltiples eventos simultáneos en el sticky de un bit del CPU; el firmware consulta las condiciones RX y TX durante cada atención.

La calculadora funciona en bucle: después de cada resultado o error imprime otro prompt. No reinicia el CPU ni reprograma la Flash entre operaciones. El cargador compara la imagen al arrancar y reprograma únicamente el primer sector de 4 KiB si cambia el firmware, igual que la variante anterior.

## Conexiones

| Señal | FPGA | Conector / destino |
|---|---|---|
| UART RX | 74 | P2 pin 12, desde Pico GP0/TX, pin físico 1 |
| UART TX | 76 | P2 pin 10, hacia Pico GP1/RX, pin físico 2 |
| GND | GND | Masa común con Pico y Flash |
| Flash CS | 83 | P2 pin 7 |
| Flash SCK | 80 | P2 pin 8 |
| Flash MOSI | 77 | P2 pin 9 |
| Flash MISO | 75 | P2 pin 11 |
| Reloj de observación | 99 | P3 pin 12 |

Se reutiliza FPGA74, antes salida CS de RAM SPI, como entrada UART RX. Esta variante elimina esa salida RAM CS; no conectar una RAM SPI a P2 pin12 durante esta prueba. Se mantiene UART a 3,3 V, 115200, 8N1. No se utiliza el MAX3232 ni el conector DB9 para estas conexiones.

## Raspberry Pi Pico

[pico_calculadora.py](pico_calculadora.py) es el cliente MicroPython. Para usarlo en la Pico, ejecutarlo desde MicroPico o subirlo como `/main.py`. La carpeta `pico/Prueba01` del repositorio también contiene este cliente como `main.py`.

Detener el receptor anterior con Ctrl+C y ejecutar el nuevo `main.py` desde MicroPico. Para que persista al reiniciar la Pico, subirlo como `/main.py`. El cliente se sincroniza con la calculadora incluso si ya imprimió su primer prompt. Si no conecta, comprobar cableado y reiniciar la FPGA; el tiempo de conexión es 30 segundos.

En la consola USB:

```text
FPGA conectada. UART RX/TX mediante interrupciones.
Operacion: 12+3
= 15
Operacion: 3-8
= -5
Operacion: 12*34
= 408
Operacion: 81/9
= 9
```

`salir` termina el cliente. Las operaciones se escriben en la consola USB de la Pico, que envía los caracteres por GP0 y recibe eco/resultado por GP1. La Pico no calcula el resultado.

## Display y LED

Se mantiene el selector de vistas: 0=PC bajo, 7=último resultado (16 bits bajos, hexadecimal), 9=contador IRQ, A=SP. El último resultado queda retenido aunque el programa prepare la operación siguiente. Un resultado negativo se representa en complemento a dos; -5 aparece FFFB. Los resultados mayores de 65535 se ven truncados a sus 16 bits bajos en esta vista, pero se imprimen completos en UART.

LED1 indica CPU activo, LED2 actividad TX, LED3 operación correcta y LED4 error de cargador o de operación. El cuarto selector conserva su función adicional de petición externa sincronizada. La ISR no envía caracteres adicionales por esa petición externa.

## Reproducir

Desde esta carpeta:

```bash
make firmware
make sim
make compile
```

Proyecto Quartus: `../build/uart_calculator_irq/quartus/uart_calculator_irq.qpf`. Archivo de programación: `../build/uart_calculator_irq/quartus/output_files/uart_calculator_irq.sof`.

Las dependencias se incluyen en `rtl/shared/`: PLL, reset, display, RAM interna, motor UART y motor SPI del cargador. No se necesita el proyecto hermano para simular o compilar.

La simulación integrada ejecuta el binario RISC-V mediante el modelo de Flash y estimula el pin UART RX. Comprueba 12 expresiones, eco de 67 bytes, interrupciones RX/TX, resultados por UART, errores y recuperación, pila y resultado retenido para display. Los resultados incluyen 3-8=-5, 9999*9999=99980001, división por cero y entrada inválida. Quartus compiló con cobertura de tiempos completa; margen mínimo 0,174 ns. La FPGA fue configurada por JTAG. La prueba física FPGA–Pico confirmó 12+3=15, 12*34=408, 81/5=16, 5+6=11 y 9999+9999=19998. La transcripción recibida se conserva en `evidencia/consola_pico.txt`.
