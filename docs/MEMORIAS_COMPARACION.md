# Comparación de memorias FemtoRV en Cyclone IV

Fecha: 8 de diciembre de 2026. Base común: `0fd1554e6b5d7c832c81f12f2c9b65e7e854ad55`. Placa objetivo RZ301 / EP4CE10E22C8, reloj CPU/UART 22,5 MHz, UART 115200, SPI de ejecución 5,625 MHz. **Ninguna variante se ha cargado en la placa, por instrucción expresa del usuario.** Los .sof están generados y listos.

## Resultados

| Variante | Ciclos calculadora, 12 operaciones | Tiempo a 22,5 MHz (ms) | Ciclos 128 ALU | LE | Registros | M9K físicos | Setup mín. (ns) | Hold mín. (ns) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| BASE | 4,416,687 | 196.297 | 384 | 5,630 | 2,754 | 4 | 19.088 | 0.185 |
| V3 | 4,449,756 | 197.767 | 640 | 4,305 | 1,765 | 5 | 18.749 | 0.186 |
| V4 | 4,428,491 | 196.822 | 512 | 4,186 | 1,708 | 4 | 19.318 | 0.185 |
| V5 | 4,444,995 | 197.555 | 640 | 5,411 | 2,796 | 1 | 18.827 | 0.185 |

Los ciclos son de simulación RTL; el tiempo es ciclos/frecuencia nominal, no una medición de placa. LE, registros y bloques son del Fitter de Quartus Prime Lite 25.1std.0.1129; los márgenes son los peores de setup y hold entre las esquinas analizadas por TimeQuest. La cobertura de tiempos se comprueba en build.tcl y todas las compilaciones terminaron sin errores. No son medidas de área ASIC ni de frecuencia máxima del chip fabricado.

## Qué memoria se implementó

| Variante | Banco de registros | Datos/pila | ROM del cargador |
|---|---|---|---|
| Base normalizada | 32×32, dos lecturas asíncronas, lógica/FF | 4 KiB en 4 M9K, como la calculadora base | Lógica |
| V3 | 32×32, 1RW síncrono, 1 M9K Single Port | Conserva los mismos 4 KiB y sus 4 M9K | Lógica |
| V4 | Una SRAM lógica 32×32, 1RW+1R, 2 M9K True Dual Port | Pila 128 B en 1 M9K; variables 128 B en 1 M9K | Lógica |
| V5 | 32×32, 1RW síncrono, 1 M9K Single Port | Pila 64 B y variables 64 B en registros/CE, 0 M9K | Lógica |

En V4 hay tres SRAM lógicas y cuatro bloques físicos. El Fitter divide el ancho de 32 bits del banco True Dual Port entre dos M9K. V5 utiliza 544 registros por memoria pequeña: 512 bits de palabras y 32 bits de salida; se verificaron sus habilitaciones de reloj en el informe de Fitter. Los totales incluyen CPU, controlador SPI, cargador, UART de arranque y operación, display, PLL, reset y depuración.

La base de comparación conserva la CPU y RAM de la calculadora funcional, pero normaliza su observación de registros igual que las variantes: diez sombras de writeback, sin leer memorias por puertos extra. Por tanto esta fila es «base con observación normalizada», no una copia de los números del antiguo .sof físico. Se incluye su fuente completa en `femtoRV/fpga_memoria_base/` de cada rama.

V4 y V5 tienen menos RAM disponible que base/V3. Su reducción de recursos no se atribuye sólo al banco de registros. El banco V3/V5 añade dos ciclos por instrucción; V4 añade uno. SPI y UART dominan la prueba completa, por eso la diferencia global es pequeña.

## Método de medición

La secuencia idéntica es `7+5`, `3-8`, `12*34`, `81/9`, `7/2`, `9/0`, `12?3`, `10000+1`, `9999*9999`, `0+0`, ` 12 + 3 ` y `1+1`. Se compara cada byte de eco y respuesta; los errores también deben recuperarse para la operación siguiente. El anfitrión espera el eco de cada carácter antes del siguiente: las cuatro configuraciones usan el mismo protocolo y no una ráfaga RX que desborde el receptor.

Para cada expresión se cuenta desde el flanco de inicio del primer carácter enviado hasta que el receptor de prueba muestrea el bit de parada del espacio final del prompt `> `. El total es la suma de las doce ventanas. Se excluyen arranque, borrado/programación de Flash y pausas entre operaciones. Los puntos son semánticamente idénticos, aunque la reubicación de SP de V4/V5 aumenta el firmware de 936 a 940 bytes. Las duraciones por expresión están en memorias_resultados.json.

`firmware/operand_bench.S` ejecuta 32 repeticiones de cuatro instrucciones ALU (128 instrucciones), sin SPI, UART ni datos en esa ventana. cpu_tb entrega instrucciones desde un modelo de ROM sin esperas. La ventana va desde EXECUTE de bench_start hasta EXECUTE de bench_end. Se obtienen 384/640/512/640 ciclos: 3/5/4/5 ciclos por instrucción; tiempos 17,067/28,444/22,756/28,444 microsegundos a 22,5 MHz. Este ensayo aísla el costo del banco y no representa el tiempo de ejecución desde Flash en la placa.

## Verificación

- CPU: operandos distintos e iguales, destino igual a operando, dependencia inmediata, ADDI/LUI/ADD/LW a x0, lectura posterior de x0, cargas, branches y CALL/RET.
- V4/V5: todas las palabras de ambas memorias, primera/última, independencia, alias heredado al cruzar el tamaño físico y reset que deshabilita escrituras sin borrar los contenidos.
- Calculadora: 12 expresiones, 67 bytes RX, eco, resultado transmitido a 115200, IRQ RX/TX y 293 restauraciones verificadas de t0/t1/t2/t3/sp. La pila máxima después de inicializar sp fue 32 B en las cuatro configuraciones.
- Variables V4/V5: 381 lecturas y 744 escrituras observadas en la ventana 0x0041xxxx; pila: 1247 lecturas y 1249 escrituras en 0x0001xxxx. En base/V3 ambas clases de datos usan la RAM común, con 1628 lecturas y 1993 escrituras. Las peticiones se cuentan en el bus real del CPU, no sólo accediendo a arrays desde el banco de prueba.
- Primitivas FPGA: el microbenchmark y las pruebas de memorias pequeñas pasaron también con altsyncram de la biblioteca de Quartus, utilizando Icarus 14 de OSS CAD Suite. Icarus 11 sirve para el modelo RTL, pero presenta un error de elaboración de puertos tri al usar esta biblioteca del fabricante; no se requiere para las pruebas RTL.
- Regresiones anteriores: SPI, HI con IRQ y Hola mundo/calculando durante TX pasaron con make test_referencia en las tres ramas.

## Ramas y reproducción

Las tres ramas son independientes; cada commit de implementación tiene como padre directo el mismo commit base. No hay una cadena V3→V4→V5.

| Rama | Variante | .sof desde la raíz de esa rama |
|---|---|---|
| memoria/v3-1rw | femtoRV/fpga_memoria_v3 | femtoRV/build/memoria_v3/quartus/output_files/memoria_v3.sof |
| memoria/v4-1rw1r | femtoRV/fpga_memoria_v4 | femtoRV/build/memoria_v4/quartus/output_files/memoria_v4.sof |
| memoria/v5-registros | femtoRV/fpga_memoria_v5 | femtoRV/build/memoria_v5/quartus/output_files/memoria_v5.sof |

Ejemplo para V3, cambiando rama y sufijo para V4/V5:

```bash
git switch memoria/v3-1rw
make test
make fpga
make -C femtoRV/fpga_memoria_v3 metrics
make -C femtoRV/fpga_memoria_base test compile metrics
```

Para comprobar el modelo del fabricante con el entorno OSS CAD Suite ya activado e Icarus 14:

```bash
export QUARTUS_ROOT="$HOME/altera_lite/25.1std/quartus"
make -C femtoRV/fpga_memoria_v3 vendor
```

Los .sof se generan localmente y no se versionan como fuentes. Los hashes y resúmenes de los archivos generados están en las evidencias de cada variante. Las rutas de los artefactos locales preparados se entregan junto con esta comparación.

## Prueba física futura, no ejecutada

Se conserva el cableado de CONEXIONES_FPGA.md: Pico GP0→FPGA74/P2-12, FPGA76/P2-10→GP1, GND común; Flash en FPGA83/80/77/75. Cargar una variante en el futuro desde su raíz de repositorio:

```bash
# V3:
"$HOME/altera_lite/25.1std/quartus/bin/quartus_pgm" -m jtag -c 1 -o "p;$(pwd)/femtoRV/build/memoria_v3/quartus/output_files/memoria_v3.sof"
# V4:
"$HOME/altera_lite/25.1std/quartus/bin/quartus_pgm" -m jtag -c 1 -o "p;$(pwd)/femtoRV/build/memoria_v4/quartus/output_files/memoria_v4.sof"
# V5:
"$HOME/altera_lite/25.1std/quartus/bin/quartus_pgm" -m jtag -c 1 -o "p;$(pwd)/femtoRV/build/memoria_v5/quartus/output_files/memoria_v5.sof"
```

Después, ejecutar `pico/Prueba01/probar_variantes.py` en la Pico con main.py del cliente disponible. Repite las mismas 12 expresiones, espera eco y compara respuestas. Estos comandos se entregan para uso posterior; no se ejecutaron ni se reclama validación física de las variantes.

## Incidencias resueltas y límites

La inferencia inicial de V4 replicaba 1024 bits para cada lectura (2048 bits). La versión final usa un banco lógico de 1024 bits en True Dual Port; su ancho necesita dos bloques físicos. La primera instrumentación de profundidad de pila contaba el valor intermedio del LUI que inicializa sp; se corrigió para empezar tras completar la inicialización, dando 32 B reales de uso. Ninguna prueba funcional final está fallando.

No se probó programación física ni UART en placa para V3/V4/V5. No se implementan SRAM externas, refresco DRAM, FIFOs RX, generación de OpenRAM/GDS ni máscaras de byte distintas de la referencia. La ausencia de FIFO exige el control por eco. La comparación usa el mismo reloj y estructura periférica, pero no iguala la capacidad de datos de variantes que la propia referencia define con tamaños distintos.
