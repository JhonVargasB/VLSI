# Implementación en FPGA

Los proyectos usan **Cyclone IV E EP4CE10E22C8**, reloj externo de 50 MHz, PLL de 22,5 MHz y UART fraccional de 115200/8N1. SCK en ejecución es 5,625 MHz (`SPI_CLK_DIV=2`). La inicialización SRAM usa 703,125 kHz (`RAM_HALF_DIV=16`). La salida de observación también es un reloj dividido, no el reloj completo del CPU.

## Compilar

```bash
export QUARTUS_ROOT=/ruta/a/quartus
make firmware VARIANTE=v3
make programador VARIANTE=v3
make fpga VARIANTE=v3
# Las ocho compilaciones, con dos trabajos simultáneos:
python3 scripts/compile_all.py
```

Se necesita Quartus Prime Lite y soporte Cyclone IV. El script TCL define dispositivo, top, fuentes, pines y SDC. La simulación habitual no necesita Quartus. Las pruebas de primitivas del fabricante sí lo necesitan:

```bash
python3 femtoRV/fpga_v3/scripts/run_units.py --vendor
python3 femtoRV/fpga_v4/scripts/run_units.py --vendor
python3 femtoRV/fpga_v5/scripts/run_units.py --vendor
```

| Versión | Programador Flash | Ejecución normal |
|---|---|---|
| Base | `femtoRV/build/flash_programmer/quartus/output_files/flash_programmer.sof` | `femtoRV/build/fpga_base/quartus/output_files/fpga_base.sof` |
| V3 | `femtoRV/build/flash_programmer_v3/quartus/output_files/flash_programmer_v3.sof` | `femtoRV/build/fpga_v3/quartus/output_files/fpga_v3.sof` |
| V4 | `femtoRV/build/flash_programmer_v4/quartus/output_files/flash_programmer_v4.sof` | `femtoRV/build/fpga_v4/quartus/output_files/fpga_v4.sof` |
| V5 | `femtoRV/build/flash_programmer_v5/quartus/output_files/flash_programmer_v5.sof` | `femtoRV/build/fpga_v5/quartus/output_files/fpga_v5.sof` |

Los SOF se generan localmente y no se versionan. El top RTL conserva el nombre `femto_23k256_top` para mantener las jerarquías y configuraciones existentes; las carpetas y proyectos principales se llaman `fpga_*`.

## Cargar manualmente

1. Comprueba el [cableado](conexiones.md), alimentación y modelo de dispositivo.
2. En Quartus Programmer selecciona USB-Blaster, JTAG y el SOF **programador** de la versión elegida. Activa Program/Configure y pulsa Start.
3. Espera por UART `FLASH PROGRAM VERIFIED` y `FLASH READY`. El programador borra el primer sector, escribe el firmware compilado y lo lee para verificarlo.
4. Sustituye ese SOF por el de **ejecución de la misma versión** y programa de nuevo.
5. El arranque configura modo secuencial de SRAM y ejecuta el firmware desde Flash. Debe imprimir `Hola mundo`, el identificador de versión y el prompt de la calculadora.
6. Ejecuta el cliente Pico y prueba `12+3`, `85*15`, `81/5`, `98*98`: resultados 15, 1275, 16 y 9604.

También se puede usar explícitamente el programador de línea de comandos. Estos comandos son para el usuario; ningún target Make los ejecuta:

```bash
"$QUARTUS_ROOT/bin/quartus_pgm" -m jtag -o 'p;femtoRV/build/flash_programmer_v3/quartus/output_files/flash_programmer_v3.sof'
# Esperar FLASH READY antes del siguiente comando.
"$QUARTUS_ROOT/bin/quartus_pgm" -m jtag -o 'p;femtoRV/build/fpga_v3/quartus/output_files/fpga_v3.sof'
```

La Flash conserva el programa al cambiar el SOF; la SRAM pierde datos sin alimentación. La compatibilidad del firmware depende del mapa de memoria, especialmente en V4/V5. La reproducción negativa `test_layout_mismatch.py` muestra el fallo al combinar firmware Base y hardware V5.

## Diagnósticos separados

```bash
make -C femtoRV/fpga_base sim_ram_asm
make -C femtoRV/fpga_base compile_ram_test
make -C femtoRV/fpga_base compile_probe
```

`compile_ram_test` genera un programador con el firmware ASM de diagnóstico; después se carga el SOF normal del CPU. `compile_probe` produce una prueba autónoma de SRAM sin CPU. Ninguna de estas comprobaciones forma parte de la ejecución normal.

[Resultados de Fitter y timing](resultados.md) · [Evidencias físicas previas](validacion_fisica.md).
