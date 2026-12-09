# GTKWave V3

make sim_gtkwave genera la captura y ejecuta las 12 operaciones. make wave abre CPU, observaciones de registros ABI, banco M9K, IRQ, buses, UART y SRAM. make wave_programmer y make wave_ram muestran otras fases.

CPU: 1 FETCH, 2 WAIT_INSTR, 4 EXECUTE, 8 WAIT_ALU/MEM, 16 READ_RS2 (V3/V5), 32 READ_DONE. Las observaciones observe_* se actualizan al escribir rd; no son puertos extra de la SRAM del banco. No se vuelca la matriz completa del banco.

En simulación, el test inicial de SRAM usa 32 palabras; hardware usa la prueba completa. Las vistas guardadas se ajustan a la captura generada, cerca del inicio del CPU. El nombre instr[31:2] refleja los bits almacenados por el núcleo.
