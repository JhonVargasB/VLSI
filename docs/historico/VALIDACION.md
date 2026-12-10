> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

> Esta página describe la integración anterior. Para las versiones actuales ver [README](../../README.md) y [resultados de memorias](RESULTADOS_MEMORIAS.md).

# Validación

Fecha: 7 de diciembre de 2026. Las pruebas se ejecutaron con Icarus Verilog 11 y binutils RISC-V. La tabla histórica corresponde a simulación; la validación física de la versión principal figura al final.

| Variante | Resultado y alcance |
|---|---|
| main: SPI unificado | PASS: divisores 1, 2 y 3; cada uno con 64 lecturas Flash y 64 escrituras/lecturas RAM de palabra, comandos, longitud de trama, orden de bytes y busy inmediato. Modelo SPI independiente de modo 0, dirección de 24 bits. No valida máscaras parciales ni componentes físicos. |
| main: CPU e IRQ | PASS: transmisión HI, dos pulsos IRQ UART, dos externas, ausencia de repetición con entrada sostenida, pila en RAM y mret; firmware sin polling. |
| main: trabajo durante UART | PASS: suma 1..32 = 528, 32 resultados parciales correctos, cálculo durante TX y continuación tras ISR, t0/t2 preservados; mensaje Hola mundo con salto de línea (11 bytes y 11 IRQ TX) y dos IRQ externas verificadas. Las señales del perfil GTKWave existen en el VCD. No es un benchmark de velocidad. |
| main: jerarquía RTL | PASS: Yosys hierarchy/proc/check sobre tt_um_femto, 0 problemas. No equivale a cierre de tiempos o compilación de placa. |
| CPU IRQ local | PASS: 30 bytes UART, inicio/parada y lecturas de x0, con modelo SPI histórico y cadencia efectiva. No valida IRQ funcional ni baud nominal. |
| Primera integración del CPU | PASS: misma regresión UART, conservando sus ediciones locales. |
| FPGA: memorias | PASS: ROM/RAM, 16 máscaras, límites, selección/reset, SW/LW, SB/LB/LBU, SH/LH/LHU y ejemplo UART. |
| FPGA: top de placa | PASS: divisores, display, indicadores, UART nominal a 115200 con DIV=1, operación proporcional DIV=3, pila y reset. Simulación; enlace UART físico pendiente. |
| cpt_test_clkdiv | PASS: reloj normal DIV=1, 4–7 ciclos/instrucción, 36 caracteres observados por el banco, pila/CSR, vistas y reset. No contiene transmisor UART físico. |
| Chip original: Python | PASS de la comparación: en dos fases 26/26 palabras correctas con desplazamiento; sin él, 0/26. En la tercera fase persisten comandos/direcciones incorrectos. No es PASS de arranque completo. |

Se excluyen de Git los binarios y VCD generados. Cada rama permite regenerar sus resultados. En main las IRQ se probaron en simulación. La UART conserva el divisor histórico: estas pruebas no certifican el baud nominal, RX ni el enlace físico. El controlador SPI recibido conserva la limitación de escrituras parciales documentada en INTEGRACION.md.

## Calculadora UART RX/TX: versión principal

- Simulación integrada: PASS, 12 expresiones, eco de 67 bytes recibidos por RX, TX y entrada/salida de ISR, pila y resultado retenido para display. Se comprueban errores y recuperación.
- Quartus: PASS para EP4CE10E22C8, CPU/UART a 22,5 MHz, cobertura temporal completa, margen mínimo 0,174 ns.
- JTAG: configuración correcta, checksum 00422DB8.
- Prueba física comunicada desde la consola de la Pico: PASS para 12+3, 12*34, 81/5, 5+6 y 9999+9999. La división es entera.

La [transcripción](PRUEBA_FISICA_CALCULADORA.md) documenta la evidencia física; el [manifiesto](../../experimental/fpga_uart_calculator/VALIDACION.json) y las evidencias de la variante registran sus resultados. La UART de esta variante utiliza temporización fraccional a 115200; las limitaciones del motor histórico indicadas arriba corresponden a la integración genérica anterior. No se afirma validación física de RAM SPI, FIFO RX ni tráfico continuo sin control de flujo.
