# Validación de la exportación

Fecha: 7 de diciembre de 2026. Las pruebas se ejecutaron sobre las copias preparadas para publicar, usando Icarus 11 del sistema y binutils RISC-V; no se programó hardware.

| Variante | Resultado y alcance |
|---|---|
| CPU IRQ local | PASS: 30 bytes UART, inicio/parada y lecturas de x0, con modelo SPI histórico y cadencia efectiva. No valida IRQ funcional ni baud nominal. |
| Primera integración del CPU | PASS: misma regresión UART, conservando sus ediciones locales. |
| FPGA: memorias | PASS: ROM/RAM, 16 máscaras, límites, selección/reset, SW/LW, SB/LB/LBU, SH/LH/LHU y ejemplo UART. |
| FPGA: top de placa | PASS: divisores, display, indicadores, UART nominal a 115200 con DIV=1, operación proporcional DIV=3, pila y reset. Simulación; enlace UART físico pendiente. |
| cpt_test_clkdiv | PASS: reloj normal DIV=1, 4–7 ciclos/instrucción, 36 caracteres observados por el banco, pila/CSR, vistas y reset. No contiene transmisor UART físico. |
| Chip original: Python | PASS de la comparación: en dos fases 26/26 palabras correctas con desplazamiento; sin él, 0/26. En la tercera fase persisten comandos/direcciones incorrectos. No es PASS de arranque completo. |

Se excluyen de Git los binarios y VCD generados. Cada rama permite regenerar sus resultados. No se han probado aún IRQ de UART ni entradas externas de interrupción porque todavía no están implementadas/conectadas en esa integración.
