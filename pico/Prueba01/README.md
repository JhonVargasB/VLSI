# Cliente UART de la calculadora FemtoRV

MicroPython para Raspberry Pi Pico H / RP2040. Ejecutar `main.py` desde MicroPico o subirlo como `/main.py` a la placa. La consola de operaciones utiliza el USB; la conexión con la FPGA utiliza UART0 a 115200, 8N1.

| Pico | FPGA RZ301 |
|---|---|
| GP0/TX, pin físico 1 | FPGA74, P2 pin 12, UART RX |
| GP1/RX, pin físico 2 | FPGA76, P2 pin 10, UART TX |
| GND, por ejemplo pin físico 3 | GND común |

El cliente espera el eco de cada carácter antes de enviar el siguiente. La FPGA hace el cálculo; la Pico sólo envía texto y muestra resultados. Ejemplos: `12+3`, `12*34`, `81/5`; `salir` termina. Los operandos son 0..9999 y la división es entera.

Véanse [conexiones de placa](../../docs/CONEXIONES_FPGA.md), [firmware](../../femtoRV/fpga_uart_calculator/firmware/calculator_uart_irq.S) y [prueba física](../../docs/PRUEBA_FISICA_CALCULADORA.md).
