# Repositorio de: Jhon Vargas

Proyecto de VLSI basado en FemtoRV: un procesador RISC-V con programa en Flash SPI, calculadora por UART e interrupciones. Se adapta a una FPGA Cyclone IV EP4CE10E22C8 de la placa RZ301.

## Montaje físico

![Montaje físico del sistema FemtoRV en FPGA](docs/imagenes/montaje_fisico.jpeg)

Vista del montaje completo usado en las pruebas de la calculadora y del enlace UART FPGA–Pico. [Resultados de la prueba física](docs/PRUEBA_UART_ANALIZADOR.md).

## Implementación actual

La referencia del proyecto reúne **FemtoRV32 con CSR e interrupciones**, **SPI compartido entre Flash y RAM** y **UART mejorada con interrupciones RX/TX**. El CPU y los controladores se implementan en la FPGA. Las variantes V3, V4 y V5 cambian el banco de registros y las memorias de datos, como se indica en la tabla inferior.

![Sistema completo: CPU, SPI compartido y UART con interrupciones](docs/imagenes/sistema_final.png)

Este es el diagrama de referencia de la integración. V4 y V5 adaptan las memorias internas según la tabla de versiones.

### UART mejorada

![Periférico UART con interrupciones RX/TX](docs/imagenes/uart_mejorada.png)

- [CPU actual](femtoRV/fpga_23k256/rtl/femtorv32_quark_un_irq.v): `mtvec`, `mstatus`, `mepc`, entrada de interrupción y retorno con `mret`.
- [UART mejorada](femtoRV/fpga_23k256/rtl/peripheral_uart_rx_tx_irq.v): recepción, transmisión e interrupciones; detectores síncronos de un ciclo.
- [SPI unificado](femtoRV/fpga_23k256/rtl/UnifiedSPI23K256.v): un bus y dos selecciones de chip.

La portada corresponde a la UART mejorada. La [UART original y los cambios](docs/UART_INTERRUPCIONES.md) se conservan como referencia de su evolución.

## Qué contiene

La Raspberry Pi Pico envía operaciones como `12+3` o `24*98` por UART a 115200 baudios. Femto calcula y devuelve el resultado. La UART genera interrupciones al recibir un carácter y al terminar de transmitir; una ISR atiende ambas. El programa principal espera las banderas que actualiza esa rutina.

La Flash W25Q128 guarda las instrucciones. La SRAM 23K256 se configura en modo secuencial y comparte SCK, MOSI y MISO con la Flash; cada chip tiene su propio CS. CPU y UART funcionan a 22,5 MHz mediante una PLL desde el oscilador de 50 MHz.

| Versión | Banco de registros | Pila y variables | Carpeta |
|---|---|---|---|
| Base | Registros internos | SRAM externa 23K256 | [fpga_23k256](femtoRV/fpga_23k256) |
| V3 | SRAM síncrona de un puerto, en M9K | SRAM externa 23K256 | [fpga_23k256_v3](femtoRV/fpga_23k256_v3) |
| V4 | SRAM con 1RW + 1R, en M9K | Dos memorias internas de 32 × 32 bits | [fpga_23k256_v4](femtoRV/fpga_23k256_v4) |
| V5 | SRAM síncrona de un puerto, en M9K | Dos memorias internas de 16 × 32 bits con habilitación de escritura | [fpga_23k256_v5](femtoRV/fpga_23k256_v5) |

Los bancos de registros de todas las versiones están dentro de la FPGA. En V4 y V5 la 23K256 queda como memoria adicional desde 0x00020000. Las macros OpenRAM se adaptan a M9K; no son memorias ASIC fabricadas dentro de la FPGA.

## Simular y ver las señales

Se necesitan Python 3, binutils RISC-V, Icarus Verilog y GTKWave. Para compilar la placa se usa Quartus Prime Lite con soporte Cyclone IV.

```bash
make sim VARIANTE=v3
make wave VARIANTE=v3
```

Cambiar `v3` por `base`, `v4` o `v5`. La simulación genera la captura FST; la vista de GTKWave incluye CPU, registros, interrupciones, UART y SPI. Los registros del banco síncrono se observan desde writeback, sin añadir puertos de lectura.

## Cargar en la FPGA

```bash
make programador VARIANTE=v3
make fpga VARIANTE=v3
```

Estos comandos compilan; no programan la placa. En Quartus Programmer:

1. Cargar el `.sof` del programador de la versión elegida y esperar `FLASH READY`.
2. Cargar el `.sof` de ejecución de esa misma versión.
3. Ejecutar el cliente [MicroPython de la Pico](pico/Prueba01/main.py).

**El `.sof` de ejecución no escribe la Flash. Al cambiar de versión hay que cargar primero su programador**, porque cada firmware utiliza su propio mapa de memoria. Reiniciar sólo el cliente de la Pico no cambia el programa de Femto.

Los archivos se generan en `femtoRV/build/`. Por ejemplo, V3 genera `flash_programmer_v3/quartus/output_files/flash_programmer_v3.sof` y `femto_23k256_v3/quartus/output_files/femto_23k256_v3.sof`. La base usa los nombres `flash_programmer` y `femto_23k256`.

## Simulaciones

Las tres variantes pasaron doce operaciones, recepción/transmisión por UART, interrupciones y restauración de registros. También se comprobaron operandos distintos, dependencias, x0 y límites de las memorias internas. Quartus compiló las tres y verificó timing. [Resultados](docs/RESULTADOS_MEMORIAS.md).

### V3

![Simulación V3 en GTKWave](docs/imagenes/simulacion_v3.png)

Banco de un puerto: rs1 y rs2 se leen en ciclos sucesivos. Pila y variables usan la 23K256 externa.

### V4

![Simulación V4 en GTKWave](docs/imagenes/simulacion_v4.png)

El banco lee los dos operandos en paralelo. Pila y variables usan memorias internas independientes.

## Prueba física UART

Las [cuatro capturas de la sesión actual](docs/PRUEBA_UART_ANALIZADOR.md) muestran el envío, el eco, `98*98=9604` y doce operaciones consecutivas correctas en la consola de la Pico. También se comprobó previamente la capacidad completa de la SRAM externa. Las simulaciones y los informes de Quartus documentan por separado las variantes V3/V4/V5.

## Conexiones y archivos

![Sistema FPGA con Flash, SRAM y Raspberry Pi Pico](docs/imagenes/conexiones_sistema.svg)

- [Conexiones de Flash, SRAM y Pico](docs/CONEXIONES_SPI.md).
- [Interrupciones y UART](docs/UART_INTERRUPCIONES.md).
- [Cliente Pico](pico/Prueba01/main.py): GP0/TX → FPGA74, FPGA76/TX → GP1/RX y GND común.
- [Calculadora anterior con RAM interna](femtoRV/fpga_uart_calculator): conserva las pruebas físicas anteriores.
- [Diseño original e integración anterior](femtoRV/README_ORIGEN.md).

Cada carpeta de versión incluye Verilog, firmware ensamblador, pruebas, proyectos de compilación y vistas GTKWave. Los archivos grandes de ondas y los binarios se generan localmente.

## De dónde se partió

El sistema parte de los repositorios del profesor [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI) y [cicamargoba/femto_UN](https://github.com/cicamargoba/femto_UN).

Para V3, V4 y V5 se partió de las arquitecturas publicadas en [dmejiaho/femto_UN_versiones](https://github.com/dmejiaho/femto_UN_versiones) y [SebastianRodriguez05/femto_UN_Pruebas](https://github.com/SebastianRodriguez05/femto_UN_Pruebas). El RTL de esas variantes coincide entre ambos repositorios. Aquí se adaptaron sus interfaces y latencias a M9K, al reloj de la placa, a la UART con interrupciones y a las memorias SPI externas.


Las rutas y commits de las implementaciones de partida se conservan en [referencias de memoria](docs/REFERENCIAS_MEMORIAS.md). [Créditos y licencias](TERCEROS.md).
