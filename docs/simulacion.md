# Simulación y pruebas

## Dependencias

Linux, Python 3.9 o posterior, GNU Make, Icarus Verilog (`iverilog`, `vvp`) y binutils RISC-V (`riscv64-unknown-elf-*`). GTKWave incluye el visor y `fst2vcd`. Yosys sólo se necesita para lint genérico. Quartus no es necesario para la simulación funcional.

```bash
# Debian/Ubuntu, instalación manual:
sudo apt install make python3 iverilog gtkwave binutils-riscv64-unknown-elf yosys
make setup
make help
```

`setup` comprueba herramientas y muestra las dependencias ausentes; no instala ni cambia el sistema.

## Ejecutar

```bash
make test VARIANTE=base
make test VARIANTE=v3
make test VARIANTE=v4
make test VARIANTE=v5
make test-all
make sim VARIANTE=v3
make wave VARIANTE=v3
make benchmark
make results
```

`test-all` ejecuta las cuatro versiones, la integración genérica y las regresiones de protocolo. Cualquier fallo detiene la ejecución con código distinto de cero. Los logs y un índice JSON quedan en `build/verification/`; las compilaciones de simulación están en `femtoRV/build/`.

| Prueba | Cobertura automática |
|---|---|
| `controller_tb.v`, divisores 1/2/3 | Flash 24 bits, SRAM 16 bits, palabras little endian, 16 máscaras, cero máscara, ausencia de WREN SRAM |
| `init_tb.v`, 12 casos | Configuración WRSR/RDSR, modo correcto, fallos de protocolo, matriz intacta |
| `cpu_tb.v` | rs1/rs2 distintos, aliases de rd, dependencias, x0, cargas, saltos y CALL/RET; benchmark de 128 instrucciones |
| `memory_tb.v` (V4/V5) | Todas las palabras, primera/última, independencia pila/variables, alias y reset |
| `ram_asm_tb.v` | CPU ejecuta diagnóstico SRAM; patrón correcto y corrupción inyectada detectada |
| `calculator_tb.v` | Programación/verificación Flash, arranque, RX/TX UART y sus IRQ, 12 operaciones, errores y recuperación, displays, pila y variables, ISR y MRET, IRQ externa mantenida/rearmada |
| `test_pico_client.py` | Cliente estricto, eco, recuperación de prompt y datos inesperados |
| `pico_sequence_tb.v` | Sincronización del cliente y dos rondas de operaciones con pausas humanas |
| `repeated_operations_tb.v` (V5) | Tres rondas de operaciones consecutivas |
| `layout_mismatch_tb.v` | Control negativo: firmware Base sobre V5 reproduce corrupción; firmware V5 supera el control |
| Integración genérica `make -C femtoRV test` | SPI, UART IRQ, IRQ externa, suma concurrente 528, restauración de pila |
| `bench_tb.v` | Polling e IRQ, mismo trabajo, bytes decodificados, suma y tiempo/esperas/latencia ISR |
| `probe_tb.v` | Diagnóstico autónomo de SRAM: dos patrones completos y fallos inyectados |

Las 12 expresiones comunes son `7+5`, `3-8`, `12*34`, `81/9`, `7/2`, `9/0`, `12?3`, `10000+1`, `9999*9999`, `0+0`, ` 12 + 3 ` y `1+1`. La división es entera. Los mensajes y ecos se comparan byte por byte; no se decide PASS por inspección visual.

## Ondas GTKWave

`make sim` genera `femtoRV/build/fpga_<versión>/sim/calculator.fst` y comprueba las referencias de las tres vistas: calculadora, programador y configuración SRAM. Las agrupaciones muestran reloj/reset, CPU, registros, bus, SPI, UART, IRQ y CSR. V3/V5 incluyen READ_RS2 y READ_DONE; V4 sólo READ_DONE.

```bash
python3 scripts/check_waves.py --variant v3
make -C femtoRV/fpga_v3 wave_programmer
make -C femtoRV/fpga_v3 wave_ram
```

![Vista representativa V3](imagenes/simulaciones/simulacion_v3.png)
![Vista representativa V4](imagenes/simulaciones/simulacion_v4.png)

Estas capturas originales se conservan como vistas representativas; las ondas actuales se regeneran mediante los comandos. No se versionan FST/VCD grandes.

Para observar sólo la lectura del banco, sin las esperas SPI, ejecuta `make -C femtoRV/fpga_v3 wave_operandos` (sustituye v3 por base/v4/v5).

El benchmark UART deja `build/benchmark/<versión>/<polling|irq>/uart.vcd`. La vista `tests/uart_concurrencia/uart.gtkw` permite comparar PC, `tx_busy`, suma, contador de instrucciones útiles, IRQ y CSR. Las tablas definen los puntos de inicio y fin en [UART](uart_interrupciones.md) y [resultados](resultados.md).

## Copia limpia

La comprobación final usa una exportación de los archivos versionados sin los directorios de compilación. Ejecuta `make setup`, `make test-all`, `make sim` y el validador de enlaces. [Registro de la revisión](auditoria/validacion_final.md).
