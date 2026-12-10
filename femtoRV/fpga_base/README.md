# FemtoRV FPGA — BASE

Implementación autocontenida del SoC para Cyclone IV EP4CE10E22C8. Reloj 22,5 MHz, UART 115200/8N1, arranque desde Flash externa e interrupciones RX/TX y externa.

[Arquitectura y diferencias](../../docs/arquitecturas_memoria.md) · [Pines](../../docs/conexiones.md) · [Resultados](../../docs/resultados.md).

```bash
# Desde esta carpeta:
make firmware
make sim_system
make sim_gtkwave
make wave
python3 scripts/run_units.py
python3 scripts/test_init.py
python3 scripts/test_ram_asm.py
# Sólo con Quartus; no programa hardware:
make compile_programmer QUARTUS_ROOT=/ruta/a/quartus
make compile_system QUARTUS_ROOT=/ruta/a/quartus
```

`rtl/` contiene CPU, periférico, SPI y adaptación FPGA. `firmware/calculator_uart_irq.S` valida el sistema; `firmware/ram_test.S` es un diagnóstico separado ejecutado por el CPU. `sim/` contiene bancos automáticos y `gtkwave/` las vistas. `evidencia/actual/` conserva los informes regenerados; los demás informes son antecedentes locales anteriores a la reorganización.

El programador y el diseño de ejecución se cargan por separado y deben corresponder a esta versión. [Procedimiento completo](../../docs/implementacion_fpga.md). El top RTL conserva su nombre histórico para mantener las jerarquías de depuración.
