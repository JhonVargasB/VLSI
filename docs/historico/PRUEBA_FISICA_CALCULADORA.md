> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# Prueba física de la calculadora UART

Fecha: 7 de diciembre de 2026. Placa RZ301 con EP4CE10E22C8, reloj interno de 22,5 MHz, Flash W25Q128FV externa y Raspberry Pi Pico H. UART 115200, 8N1, niveles 3,3 V.

La FPGA ejecuta el ensamblador desde la Flash, utiliza RAM interna para pila y buzón RX, y atiende interrupciones RX/TX de UART. La Pico envía los caracteres con control de flujo por eco y muestra los resultados en la consola USB.

## Consola recibida

Transcripción aportada desde la consola de la Pico; se conserva también como [texto](../../experimental/fpga_uart_calculator/evidencia/consola_pico.txt). Los prompts parciales se mantienen tal como fueron copiados.

```text
Operacion: 12+3
= 15
Operacion: 12*34
= 408
Operacion: 81/5
= 16
Oper81/5
= 16
Oper81/5
= 16
Operacion: 5+6
= 11
Operacion: 9999+9999
= 19998
Operacion:
```

## Alcance

Se confirma el enlace físico bidireccional y la ejecución continuada de suma, multiplicación y división entera. `81/5=16` es el cociente; el resto 1 no se imprime. El ensayo es funcional, no una medida de aceleración frente a polling ni una captura de las señales internas de interrupción.

La simulación integrada comprueba además resta negativa, división por cero, formato incorrecto, límites de operandos, recuperación después de errores, 67 caracteres RX, pila y resultados para display. La consola física suministrada no documenta esos casos adicionales.

Quartus compiló para EP4CE10E22C8 con margen mínimo de 0,174 ns; la configuración JTAG terminó correctamente, checksum 00422DB8. El [manifiesto](../../experimental/fpga_uart_calculator/VALIDACION.json), [log de simulación](../../experimental/fpga_uart_calculator/evidencia/simulacion.txt) y [resumen de tiempos](../../experimental/fpga_uart_calculator/evidencia/quartus_timing.txt) permiten distinguir cada comprobación.

## Sesión posterior

Ver las [capturas del analizador y las doce operaciones consecutivas del 9 de diciembre](PRUEBA_UART_ANALIZADOR.md). Esta página conserva la prueba inicial del 7 de diciembre.
