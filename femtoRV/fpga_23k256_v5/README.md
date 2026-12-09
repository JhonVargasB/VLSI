# FemtoRV V5: SPI externo y calculadora IRQ

Basado en fpga_23k256 y en la referencia de memoria documentada en ../../docs/REFERENCIAS_MEMORIAS.md.
Programador separado: flash_programmer_v5.sof. Ejecución: femto_23k256_v5.sof.
Mismos pines, PLL 22,5 MHz, UART 115200 8N1 y CS SRAM FPGA73. No se programa hardware automáticamente.

Banco: 1RW síncrono, lectura sucesiva en M9K de FPGA.
Pila/variables: internas CE 16x32 cada una, SP 0x10040.
SRAM externa adicional en 0x00020000–0x00027FFF; comprobación SW/LW en firmware antes de iniciar.
V4/V5 conservan las ventanas internas 0x0001xxxx (pila) y 0x0041xxxx (variables), con alias según tamaño. La 23K256 no sustituye esas dos memorias.
Los registros visibles son observaciones de writeback sin puertos de lectura adicionales. x0 se fuerza en la interfaz del banco.

Desde esta carpeta: make compile_programmer; make compile_system; make sim_gtkwave; make wave.
La simulación integrada usa 32 palabras en el test inicial de SRAM para acortar el arranque; hardware usa 8192 y la prueba autónoma completa de SRAM se conserva en fpga_23k256. La simulación de CPU comprueba operandos, dependencias y x0; la integrada comprueba 12 operaciones, IRQ, pila y datos.
Primero cargar el programador propio de esta variante y esperar FLASH READY, luego su .sof de ejecución. Los firmwares V3/V4/V5 no son intercambiables.
