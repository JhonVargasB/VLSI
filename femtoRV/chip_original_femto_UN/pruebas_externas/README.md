# Simulación del chip original, sin modificar su hardware

Base fija: `../original/`, repositorio `cicamargoba/femto_UN`, commit `f15fccd61c0d7f772b568227f1c214a571f5258e`. El Makefile lee sus seis fuentes indicadas en `info.yaml` e instancia el wrapper real `tt_um_femto`, incluido el registro original de reset. No se copia ni adapta el RTL, no se usa `BENCH`, no se inicializan/ fuerzan registros de CPU y no se cambian parámetros internos de los controladores. Antes y después de simular se comprueba la integridad de los 39 archivos.

## Uso

Desde una terminal:

```sh
cd /home/jhon/Projects/ASIC/reference/VLSI/femtoRV/chip_original_femto_UN/pruebas_externas
make sim
```

Ensambla el ejemplo, carga la imagen SIN desplazar en el modelo externo de Flash, simula 1000 microsegundos a 27 MHz y abre GTKWave con los grupos CPU, BUS / DECODIFICADOR, MAPPED/FLASH, FLASH EXTERNA / COMANDO RECIBIDO, MAPPED/RAM y MAPPED/UART.

El ejemplo predeterminado es `firmware/hello_uart.S`: tres operaciones aritméticas y envío de texto mediante polling, sin CSR ni pila/RAM para aislar inicialmente la lectura de Flash. Es firmware externo de prueba, no un archivo del commit conservado. El CPU de esta versión es `femtorv32_quark.v`, no la versión con interrupciones de la otra rama.

```sh
make comprobar_script         # Prueba aislada: mismo controlador, sin/con Python y tres fases.
make sim_compensada           # Simula chip completo con imagen desplazada y abre GTKWave.
make sim_only                 # Simula sin abrir GTKWave.
make sim_only SHIFT=1         # Lo mismo con compensación de la imagen.
make wave                    # Reabre las ondas sin compensación.
make wave SHIFT=1            # Reabre las ondas compensadas.
make sim PROGRAMA=aprendizaje # Programa corto: t0=10, t1=13, t2=23 y bucle final, si se ejecuta bien.
make sim SIM_US=5000          # Más tiempo de simulación.
make sim CLOCK_HZ=23961600    # Cambia SOLO el reloj externo, como sería posible físicamente.
```

Usar los mismos parámetros `PROGRAMA`, `SHIFT` y `CLOCK_HZ` al reabrir con `make wave`. Las salidas viven en `build/<programa>_<normal|compensada>_<reloj>/`: ELF, listado de instrucciones `programa.lst`, binarios, bytes de Flash `programa.hex` y `femto_TB.vcd`. `SIM_US` cambia la duración y reemplaza las ondas de ese caso.

## Vista GTKWave

`test_femto2.gtkw` es una copia de la vista habitual de `VLSI/femtoRV/test_femto2.gtkw`. Mantiene sus divisiones y los alias t0/x5, t1/x6, t2/x7, a0/x10, ra/x1 y sp/x2. Solo se adaptaron las rutas a `femto_TB.chip.femto0`, se retiraron mtvec/mstatus (no existen en este CPU) y se añadieron señales de bus, RAM, UART y comando recibido por la Flash.

Las señales `femto_TB.x0` a `x31` son cables de observación conectados directamente al banco real del CPU; evitan advertencias de Icarus al volcar memorias y no intervienen en su ejecución. Los registros sin inicialización pueden verse como X, igual que en el RTL original.

`sim/verificar_vista.py` comprueba automáticamente que todas las señales seleccionadas existen en el VCD. El archivo habitual del otro proyecto permanece intacto.

## Qué se simula y qué significa el resultado

`sim/SpiMemory.v` es un modelo EXTERNO de protocolo SPI modo 0: captura MOSI en subida de SCK y actualiza MISO en bajada, con comando de 8 bits y dirección de 24 bits. La Flash admite READ 03; la SRAM admite READ 03 y WRITE 02 secuencial. Comandos distintos no se reinterpretan como READ. No implementa programación/borrado de Flash, WREN de FRAM, ID, todos los modos ni verificaciones temporales de un componente específico. Los retardos de asentamiento son de 1/2 ps, no los tiempos físicos de un datasheet. Su función es observar el protocolo sin ocultar los defectos mediante el modelo antiguo.

El SRAM genérico arranca a cero por conveniencia del banco; una SRAM física tiene contenido indeterminado y requiere inicialización del firmware antes de leerla.

`make sim` termina al alcanzar el tiempo configurado aunque el PC se vuelva X o se lean instrucciones incorrectas. La finalización no se anuncia como ejecución exitosa. En la consola se muestran los primeros comandos SPI y el total de transacciones/comandos inválidos. En GTKWave, `FLASH EXTERNA / COMANDO RECIBIDO` permite ver 03 frente a 06.

`sim/fix_shift.py` se copió SIN CAMBIOS de `VLSI/femtoRV/firmware/asm/fix_shift.py`. Con `SHIFT=1`, se aplica un bit a la derecha a la imagen completa de Flash, incluidos sus bytes de guarda; no se cambia el comando generado por el chip ni la RAM.

Resultados comprobados con este ejemplo:

- Prueba aislada de 26 palabras: sin compensación, 0/26 correctas en las dos fases donde llega READ; con Python, 26/26 correctas en ambas fases. En la tercera fase el comando/dirección es incorrecto en las 26 lecturas con ambas imágenes.
- Chip completo: sin compensación se observan comandos 06 y datos corruptos. Con compensación siguen existiendo comandos erróneos; la salida UART no es un Hello World correcto. No se ha certificado el arranque completo del chip.
- El monitor UART de consola utiliza el periodo EFECTIVO de 208 ciclos/bit del RTL, para observar lo que se transmite. No es una prueba de recepción nominal a 115200: a 27 MHz el baud efectivo es aproximadamente 129808. La compensación de reloj para 115200 corresponde a 23,9616 MHz en esta versión.
- La vista se verificó automáticamente contra el VCD. Los 39 archivos originales siguen íntegros y en solo lectura.

## Herramientas

No se instaló software. Se utiliza Python 3, binutils `riscv64-unknown-elf-*`, GTKWave y, por defecto, `/usr/bin/iverilog` + `/usr/bin/vvp` (Icarus 11 instalado). Se fijan esas rutas porque otras versiones, como las que puede activar OSS CAD Suite, pueden rechazar declaraciones posteriores al uso en este RTL antiguo. Puede indicarse otro par compatible con `IVERILOG=... VVP=...`; no se modifica el original para adaptar el compilador.

Solo se deben modificar archivos de esta carpeta de experimentos. `../original/` es la referencia que representa el hardware fijo.
