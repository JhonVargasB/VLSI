# Auditoría de referencias V3/V4/V5

Revisión: 8 de diciembre de 2026. Las ramas nuevas parten del mismo commit funcional `0fd1554e6b5d7c832c81f12f2c9b65e7e854ad55` de JhonVargasB/VLSI. Los identificadores de commit fijan la revisión, sin depender de cambios posteriores de main.

| Repositorio | Commit / rama revisada | Rutas y uso |
|---|---|---|
| [dmejiaho/femto_UN_versiones](https://github.com/dmejiaho/femto_UN_versiones) | `de5b20bc2ddd9d9ff4751bb6835547ddc540a01c`, main | Referencia arquitectónica principal: `v3_spi_unico_openram_irq/rtl/`, `v4_memorias_dualport/rtl/`, `v5_memorias_4x2/rtl/`. |
| [SebastianRodriguez05/femto_UN_Pruebas](https://github.com/SebastianRodriguez05/femto_UN_Pruebas) | `2b4f33a9e01a8fa09b6919e243e1546e44ad582f`, main | Las mismas tres carpetas. Los 29 archivos RTL comparados tienen los mismos SHA de blob que dmejiaho. No constituyen dos implementaciones independientes. |
| [dvillamor0/femto_UN](https://github.com/dvillamor0/femto_UN) | main `90761b265736f8d5d453cda2a2f1c1697db25343`; rama dvillamor `dd14f724de6dfc903d271fb67aff9e204a52def9`; localizada también feature/latches-en-registros `665f4e9da71c34f241250b788f2593ff75d51d0a` | En dvillamor: `src/femto_regfile_sram.v`, `src/femto_stackram.v`, `src/femto_miniram.v`; banco 1RW+1R y SRAM de 128 B. Sus interfaces admiten máscaras de byte y su mapa/placa ECP5 difieren. No se copian sus pines. |
| [mperezvar/VLSI](https://github.com/mperezvar/VLSI) | main `94721c4d97fea4ef63e30f3000f9fedf3e221317`; localizada spi-nuevo `1a699fa9828b070f2c3344561a4e84ad5cc94b5f` | `femtoRV/OpenLane/src/femtorv32_quark_un_irq.v`, README y pruebas cocotb/síntesis. El CPU de main coincide byte a byte con el del profesor indicado abajo. El enlace repetido para csuarezas se revisó una sola vez. |
| [jlvillalobosj/TemasAvanzadosElectronicaDigital](https://github.com/jlvillalobosj/TemasAvanzadosElectronicaDigital) | `e29810dec16ea6f100abdb5e40d022a27f6eaf72`, main | README, `CocoTB/README.md`, `MemoryFlash_RAM/`, `SPI_MemoryFlash/`, `SPI_MemoryRAM/`: documentación de PCB, memorias externas y pruebas. No aporta los bancos V3/V4/V5 que se usan aquí. |
| [Dylan-Yusseph/Temas_Avanzados_Electronica_Digital_UNAL](https://github.com/Dylan-Yusseph/Temas_Avanzados_Electronica_Digital_UNAL) | `2ff1bc38bbd57d2d31a157ded44c7694d8b013c3`, main | `03_OpenRAM_Pila/rtl/stack_ram.v`, `04_RAM_Variables/rtl/variable_ram.v`, `12_Banco_Registros_OpenRAM/rtl/femtorv32_quark.v`: otra integración SRAM y banco 1RW+1R. Se localizan `sim/test_regfile.py`, `sim/test_irq.py`, `sim/test_soc_unificado.py`. |
| [cicamargoba/femto_UN](https://github.com/cicamargoba/femto_UN) | `b28ff83f1ba792a73498959afa75af0b4f40dfb5`, main | `src/femtorv32_quark.v`, diseño fabricado y pruebas de referencia. No se modifica el chip original. |
| [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI) | main `d9c065f82681db04c25e5e15a3b7f012a2134f36`; localizada RAM `431b2f89c8719f827cd4e9d01838cbfd92c5f9d3` | `femtoRV/OpenLane/src/femtorv32_quark_un_irq.v`, banco original y CSR. Su blob `486114d4cd0e8e0d908c3c203438028ed65cbcc6` coincide con mperezvar/main. |

## RTL que define cada variante

- **V3:** `v3_spi_unico_openram_irq/rtl/regfile_openram.v` y `femtorv32_quark_un_irq.v`. SRAM lógica 32×32, en/we/addr/din/dout. WAIT_INSTR solicita rs1, READ_RS2 captura rs1 y solicita rs2, READ_DONE captura rs2. Dos ciclos adicionales por instrucción. Escritura de rd en EXECUTE/WAIT_ALU_OR_MEM; x0 se enmascara en lectura y no se escribe.
- **V4:** `v4_memorias_dualport/rtl/regfile_dualport.v`, `femtorv32_quark_un_irq.v`, `femto.v`. Puerto 0 lee rs2 o escribe rd; puerto 1 lee rs1. WAIT_INSTR solicita ambos y READ_DONE los captura: un ciclo adicional. `stack` y `sram` son macros 32×32, 128 B cada una, en ventanas 0x0001xxxx y 0x0041xxxx, con dirección de palabra `[6:2]`.
- **V5:** `v5_memorias_4x2/rtl/regfile_openram.v`, `femtorv32_quark_un_irq.v`, `ram16x32.v`, `icg.v`, `decodificador.v`, `femto.v`. Banco igual al de V3. Pila y variables son 16×32, 64 B cada una, dirección `[5:2]`; cada palabra tiene una habilitación de escritura. El reloj condicionado de ASIC se representa en FPGA con un reloj común y CE, sin relojes fabricados con LUT.

## Latencia y mapa

Las macros OpenRAM de referencia capturan controles en posedge, acceden en negedge y estabilizan la salida antes del posedge siguiente. Las equivalentes FPGA hacen una lectura síncrona en posedge y el CPU captura en el siguiente posedge: se conserva la latencia arquitectónica de un ciclo, no el comportamiento analógico ni los retardos DELAY/T_HOLD de Sky130.

Las memorias V4/V5 no añaden busy; la petición de lectura se presenta en EXECUTE y el dato se captura en WAIT_ALU_OR_MEM. La pila original V3 conserva el adaptador MappedDataMemory con su handshake y máscaras. Las memorias V4/V5 efectúan una escritura de palabra completa ante cualquier máscara no nula, como la referencia; la calculadora usa SW. La selección por 16 bits altos y el índice reducido producen alias al superar 128/64 B dentro de cada ventana. Las pruebas verifican este comportamiento, en lugar de inventar una protección de límites distinta.

## Adaptación y pruebas reutilizadas

Se conserva el CPU/CSR/ALU/IRQ funcional del commit base y se portan únicamente la interfaz de banco y sus estados de lectura. No se sustituye toda la CPU por otra revisión. Se conserva la calculadora de 115200 baudios, la UART RX/TX, el cargador, SPI, PLL de 22,5 MHz y los pines ya probados.

El banco original de 12 expresiones y el modelo NOR independiente del proyecto se reutilizan para cada variante, añadiendo conteo de ciclos, tráfico de memorias y un scoreboard de restauración de ISR. Las pruebas anteriores de SPI/IRQ se ejecutan con `make test_referencia`. Los bancos de otros repositorios usan tops, macros, baud y placas distintos: se localizaron como referencia, pero no se reportan como ejecutados aquí. Se añaden pruebas propias de operandos/x0 y memorias pequeñas, además de simulación de las primitivas altsyncram con la biblioteca instalada de Quartus.

## Implementación FPGA y depuración

Las salidas antiguas leían directamente registerFile[...]. Se sustituyen por diez registros sombra de writeback, iguales en las cuatro configuraciones, sin introducir puertos de lectura en SRAM. Esta observación forma parte del área medida; no se interpreta como área ASIC de OpenRAM.

La primera inferencia duplicaba el banco de V4 en dos M9K. Se descartó para la comparación final. `M9KMacros.v`, con `FPGA_M9K` en Quartus, selecciona explícitamente SINGLE_PORT para V3/V5 y BIDIR_DUAL_PORT para V4, con escritura del puerto B deshabilitada. El banco V4 es una sola memoria lógica de 1024 bits, pero el Fitter necesita dos M9K físicos para su ancho de 32 bits en modo True Dual Port: cuatro M9K en total con pila y variables. No se confunde el número de instancias lógicas con el de bloques físicos. La inferencia inicial guardaba dos copias (2048 bits); el mapeo explícito elimina esa duplicación lógica, aunque el número físico de M9K del banco sigue siendo dos. Las memorias V5 se conservan como registros/CE (544 registros por memoria, incluida salida), sin M9K de pila o variables.

No se genera un GDS OpenRAM ni se incorpora una macro Sky130 físicamente dentro de la FPGA. No se instalan herramientas ni se alteran entornos. La advertencia de la ROM de arranque de 59 bloques frente a su profundidad física redondeada se conserva: las posiciones adicionales no se direccionan. El firmware y su relleno verificados son los 59 bloques válidos.

El [manual Cyclone IV, capítulo Memory Blocks, modo True Dual-Port](https://www.mouser.com/pdfDocs/cyclone4-handbook.pdf#page=47) limita ese modo a 16 bits de datos por bloque (18 con paridad). Esto explica la división en dos bloques del banco de 32 bits; la medida publicada procede del Fitter, no de una estimación a partir de capacidad.
