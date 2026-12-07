# VLSI · FemtoRV

Sistema RISC-V basado en FemtoRV, con periféricos, firmware ensamblador, simulación y pruebas en FPGA Cyclone IV.

## Versión principal

Calculadora con interrupciones UART de recepción y transmisión, programa en Flash externa W25Q128FV y RAM interna de FPGA para la pila. Funciona en la placa RZ301 / EP4CE10E22C8 con reloj de 22,5 MHz. La Raspberry Pi Pico envía las operaciones por UART y presenta los resultados por USB.

La prueba física confirmó `12+3=15`, `12*34=408`, `81/5=16`, `5+6=11` y `9999+9999=19998`. Se conserva la [salida de consola](femtoRV/fpga_uart_calculator/evidencia/consola_pico.txt) y se explica su alcance en [prueba física](docs/PRUEBA_FISICA_CALCULADORA.md).

- [Sistema FPGA y guía de compilación](femtoRV/fpga_uart_calculator/README.md).
- [Programa ensamblador](femtoRV/fpga_uart_calculator/firmware/calculator_uart_irq.S).
- [UART RX/TX con interrupciones](femtoRV/fpga_uart_calculator/rtl/peripheral_uart_rx_tx_irq.v).
- [Cliente MicroPython de la Pico](pico/Prueba01/main.py).
- [Conexiones y detalles de la FPGA](docs/CONEXIONES_FPGA.md).

## Uso

```bash
git clone https://github.com/JhonVargasB/VLSI.git
cd VLSI
make sim          # calculadora: CPU, Flash y UART RX/TX
make test         # calculadora y regresión de la integración anterior
make fpga         # compila la calculadora en Quartus
```

Se requieren Python 3, binutils `riscv64-unknown-elf`, Icarus Verilog y, para compilar la placa, Quartus Prime Lite con soporte Cyclone IV. `QUARTUS_ROOT` permite elegir su instalación. Las fuentes necesarias se incluyen en el repositorio; no se requieren otros proyectos locales. Los binarios, VCD y archivos de compilación se generan localmente.

La calculadora acepta dos operandos decimales de 0 a 9999 y un operador `+`, `-`, `*` o `/`. La división devuelve el cociente entero. El cliente espera el eco de cada carácter: este control de flujo evita desbordar el receptor de un byte mientras el CPU obtiene instrucciones por SPI.

## Diagrama de referencia

![Diagrama de bloques del sistema FemtoRV](docs/imagenes/sistema_completo.drawio.png)

Este diagrama documenta la referencia con controladores SPI separados. La variante principal utiliza SPI unificado para acceder a Flash y RAM interna para datos; su cableado está documentado en [CONEXIONES_FPGA.md](docs/CONEXIONES_FPGA.md). La [integración genérica anterior](docs/INTEGRACION.md) conserva el diseño compartido Flash/RAM SPI.

## Organización

| Rama o carpeta | Contenido |
|---|---|
| `main`, `femtoRV/fpga_uart_calculator/` | Versión principal: calculadora FPGA, IRQ RX/TX, Flash externa, RAM interna, simulación y evidencias físicas. |
| `main`, `femtoRV/OpenLane/` y `femtoRV/sim/` | Integración genérica anterior, IRQ TX/externa y SPI compartido Flash/RAM; regresión conservada. |
| [referencia/chip-original](https://github.com/JhonVargasB/VLSI/tree/referencia/chip-original) | RTL del chip original y pruebas externas SPI. |
| [desarrollo/cpu-irq](https://github.com/JhonVargasB/VLSI/tree/desarrollo/cpu-irq) | Integración inicial del CPU con CSR e interrupciones. |
| [fpga/cyclone-iv](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv) | Experimentos anteriores de placa, memorias internas, displays y Pico. |
| [historial/cpu-nueva](https://github.com/JhonVargasB/VLSI/tree/historial/cpu-nueva) | Primera integración del CPU y documentación de ensamblador. |

## Documentación

- [Estado de implementación](docs/ESTADO.md).
- [Resultados y alcance de validación](docs/VALIDACION.md).
- [Origen de componentes y licencias](TERCEROS.md).
