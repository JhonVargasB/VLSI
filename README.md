# VLSI · FemtoRV · Memoria V5

Rama independiente desde `0fd1554e6b5d7c832c81f12f2c9b65e7e854ad55`, calculadora UART con IRQ RX/TX. Conserva reloj de 22,5 MHz y pines de la RZ301 / Cyclone IV EP4CE10E22C8.

- [Implementación V5](femtoRV/fpga_memoria_v5/README.md).
- [Comparación base/V3/V4/V5 y comandos](docs/MEMORIAS_COMPARACION.md).
- [Auditoría de referencias, commits y rutas](docs/MEMORIAS_REFERENCIAS.md).
- [Conexiones FPGA y Pico](docs/CONEXIONES_FPGA.md).
- [Firmware ensamblador](femtoRV/fpga_memoria_v5/firmware/calculator_uart_irq.S).
- [Base con la misma instrumentación](femtoRV/fpga_memoria_base/README.md).

```bash
make test
make fpga
make -C femtoRV/fpga_memoria_v5 metrics
```

La simulación y la compilación Quartus están verificadas. Los .sof se generan en femtoRV/build/. **No se cargó ninguna variante en la placa**, por instrucción del usuario. El sistema de calculadora funcional original sigue en `femtoRV/fpga_uart_calculator/`; las regresiones genéricas se conservan con `make test_referencia`.

## Diagrama de referencia

![Sistema de referencia](docs/imagenes/sistema_completo.drawio.png)

Este diagrama histórico muestra la referencia con SPI separados; las variantes de esta rama usan la organización de memorias descrita en su README.
