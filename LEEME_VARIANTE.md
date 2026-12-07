# CPU IRQ elegido

Fuente activa: `femtoRV/OpenLane/src/femtorv32_quark_un_irq.v`. CPU y periféricos de esta rama no son los del chip congelado.

```bash
cd femtoRV
python3 scripts/verify_cpu_uart.py --iverilog /usr/bin/iverilog --vvp /usr/bin/vvp
```

Este ensayo usa el modelo SPI histórico del proyecto y la cadencia UART efectiva del RTL: no valida Flash física, baud nominal ni IRQ funcionales. La última captura del ensayo se registra en docs/VALIDACION.md. El puerto interrupt_request sigue sin conectar.

Diagramas elegidos: `femtoRV/diagrams/estudio/cpu_irq_actual/`, en PNG/SVG/PDF. Sus hashes documentan a qué fuentes corresponden.

El Makefile histórico queda conservado, pero los flujos ASIC y binarios de terceros no forman parte de esta exportación. El comando explícito anterior es el punto de entrada reproducible para el ensayo UART.

El Makefile principal de esta exportación regenera firmware y ondas bajo build/. El Makefile anterior se conserva como Makefile.legacy; no se modificó RTL. También puede usarse make test o make sim.
