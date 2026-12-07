# Raspberry Pi Pico · pruebas UART

Programas MicroPython para Raspberry Pi Pico H (RP2040). La consola de resultados utiliza el USB de la Pico; UART0 recibe la señal procedente de la FPGA.

## Archivos

| Archivo | Función |
|---|---|
| `main.py` | Receptor UART0 a 115200 baudios, 8N1. Muestra texto y bytes hexadecimales en la consola USB. |
| `prueba_uart_local.py` | Loopback UART0 entre GP0 y GP1, con tres transmisiones y verificación del resultado. |
| `main_blink_original.py` | Ejemplo independiente de parpadeo del LED integrado. |
| `LEEME_UART.txt` | Notas de conexión y diagnóstico. |

## Conexión con la FPGA

| Señal | Conexión |
|---|---|
| TXD lógico de FPGA | GP1 / RX de Pico, pin físico 2. En la placa RZ301 corresponde a P1, pin 7. |
| GND de FPGA | GND de Pico, por ejemplo pin físico 3. |
| GP0 / TX de Pico | Sin conectar para la prueba de recepción. |

Se utilizan niveles de 3,3 V y la señal anterior al MAX3232, no el DB9 RS232. El pin 114 identifica la pata del FPGA; no es la posición del conector P1.

## Recepción del programa FPGA

1. Utilizar la rama `fpga/cyclone-iv` y el top que transmite por UART. El proyecto `cpt_test_clkdiv` no contiene transmisor UART físico.
2. Copiar `main.py` al sistema de archivos de la Pico como `/main.py` mediante MicroPico u otra herramienta MicroPython.
3. Ejecutar el programa y abrir la consola USB. Debe aparecer el mensaje de receptor listo.
4. Cargar o reiniciar el diseño UART de la FPGA y observar los bytes recibidos.

`BAUDRATE`, `RX_GP` y `TX_GP` se configuran al inicio de `main.py`. No se incluyen el entorno virtual, el firmware UF2 ni instaladores. Estos archivos no cargan programas automáticamente en las placas.

## Loopback local

1. Detener el receptor.
2. Desconectar TXD de la FPGA de GP1.
3. Unir GP0, pin físico 1, con GP1, pin físico 2.
4. Ejecutar `prueba_uart_local.py`. El resultado esperado es `3/3`.
5. Retirar el puente GP0-GP1 antes de reconectar la FPGA.

## Estado

El loopback local de la Pico obtuvo 3/3. El enlace físico FPGA-Pico sigue pendiente de validación. Los programas publicados conservan el código de prueba existente; no se ha realizado una prueba nueva sobre hardware durante esta actualización de documentación.
