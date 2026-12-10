# FemtoRV v5 — ejecución normal y diagnóstico ASM

CPU, UART, controlador SPI, PLL y display están en la FPGA EP4CE10E22C8. Programa en Flash W25Q128. Memorias: pila/variables internas de 16×32 bits en registros CE; 23K256 adicional en 0x00020000–0x00027FFF. Los pines y el reloj de 22,5 MHz se conservan.

## Arranque normal

El diseño de ejecución no programa Flash ni prueba el contenido de la RAM. Sólo envía `01 40` (modo secuencial de 23K256) y `05` (confirma configuración). No lee ni escribe direcciones de datos durante esa inicialización. Después libera el CPU y éste ejecuta el ensamblador desde Flash. `ram_done` significa configuración terminada.

El firmware de calculadora empieza con `Hola mundo`, continúa con su identificación y recibe operaciones por UART con IRQ RX/TX. V4/V5 también comprueban un único dato de la ventana SRAM externa desde su firmware; no recorren toda la RAM.

```bash
make compile_programmer  # firmware de calculadora incluido en el cargador
make compile_system      # hardware de ejecución, independiente del firmware
```

Cargar `flash_programmer_v5.sof`, esperar FLASH READY y después cargar `femto_23k256_v5.sof`. Para cambiar firmware, volver a usar su programador. Ambos se generan en `../build/`, dentro de sus carpetas quartus/output_files. No se programa hardware desde make.

## Prueba completa ejecutada por el CPU

[firmware/ram_test.S](firmware/ram_test.S) prueba los 32 KiB de la SRAM externa con dos patrones. Escribe y verifica cada palabra; no usa pila ni interrupciones y transmite por UART consultando el estado de TX. La calculadora conserva sus interrupciones. El test altera el contenido de la SRAM, no la Flash.

```bash
make compile_ram_test
```

Cargar `flash_programmer_v5_ram_test.sof`, esperar FLASH READY y luego el mismo `femto_23k256_v5.sof` de ejecución normal. Ahora el programa de Flash es el diagnóstico:

```text
Hola mundo
RAM ASM START
RAM ASM A OK
RAM ASM PASS
```

Para ver el diagnóstico usar `pico_monitor_23k256.py` (sólo recepción), no el cliente interactivo de calculadora. Ante un dato incorrecto informa `RAM ASM FAIL`. Al terminar entra en un bucle detenido; no repite escrituras. Para volver a la calculadora, cargar primero su programador normal y después su .sof de ejecución.

La prueba autónoma anterior sigue disponible como `sram23k256_probe.sof` en la carpeta base; no forma parte del arranque normal.

## Simulación y GTKWave

```bash
make sim_gtkwave  # programa Flash en el modelo y prueba 12 operaciones e IRQ
make wave         # CPU, registros, interrupciones, UART y SPI
make wave_ram     # configuración inicial de SRAM, sin barrido de memoria
make sim_ram_asm  # diagnóstico ASM: 32 palabras y corrupción inyectada
```

La simulación ASM usa 32 palabras para acortar la prueba; el programador de diagnóstico para FPGA incluye 8192 palabras (32 KiB). La simulación comprueba que el arranque sólo cambia el registro de modo y conserva el contenido de la RAM.

## Conexiones

Flash /CS FPGA83/P2-7; SRAM /CS FPGA73/P2-13; SCK FPGA80/P2-8; MOSI FPGA77/P2-9; MISO FPGA75/P2-11. Ambas a 3,3 V, HOLD alto y GND común; pin3 de 23K256 NC. UART TX FPGA76/P2-10 → Pico GP1 y Pico GP0 → RX FPGA74/P2-12. UART 115200, 8N1.
