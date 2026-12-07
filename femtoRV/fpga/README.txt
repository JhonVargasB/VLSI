MEMORIAS INTERNAS PARA FPGA - rama prueba/fpga-memoria

Variante minima de estudio: consultar CPU_ESTUDIO.txt.
make cpu_debug_compile genera cpu_debug.sof con uart_full_demo original,
una instruccion por segundo y sin UART/SPI/multiplicador.

El sistema SPI original sigue disponible con make sim.
El top físico nuevo está en fpga/rtl/fpga_top.v, por encima de fpga/rtl/femto.v.
Consulta TOP_PLACA.txt para sus conexiones, switches, displays y comandos.
El proyecto Quartus elige el femto de FPGA en lugar de OpenLane/src/femto.v.

Módulos nuevos (fpga/rtl/):
  ProgramROM.v          Almacenamiento de programa, lectura síncrona, INIT_FILE.
  DataRAM.v             Almacenamiento de datos, lectura síncrona y 4 byte enables.
  MappedProgramMemory.v Interfaz CPU -> ProgramROM, con chip select, dirección y busy.
  MappedDataMemory.v    Interfaz CPU -> DataRAM, con lectura, escritura, máscara y busy.

Capacidad por defecto de cada memoria:
  ADDR_WIDTH=10: 1024 palabras x 32 bits = 4096 bytes.
  Programa: 0x00000000 .. 0x00000FFF (BASE_ADDR=0).
  Datos:    0x00010000 .. 0x00010FFF (BASE_ADDR=0x10000).
  La memoria se direcciona por palabras internamente; la CPU selecciona bytes.
  INIT_FILE usa una palabra hexadecimal de 32 bits por línea, no bytes SPI.
  DataRAM agrupa cuatro bancos de 1024 bytes para implementar los byte enables;
  la interfaz de CPU sigue siendo una palabra de 32 bits.

Conexiones de las memorias en la integración:
  CPU.mem_addr    -> mem_addr de ambas interfaces.
  CPU.mem_rstrb   -> mem_rstrb de ambas interfaces.
  cs_prog        -> MappedProgramMemory.cs.
  cs_ram         -> MappedDataMemory.cs.
  CPU.mem_wdata   -> MappedDataMemory.mem_wdata.
  CPU.mem_wmask   -> MappedDataMemory.mem_wmask (se conservan los 4 bits).
  mem_rdata de interfaces -> MUX de lectura -> CPU.mem_rdata.
  busy de programa OR busy de lectura de datos -> CPU.mem_rbusy.
  busy de escritura de datos -> CPU.mem_wbusy.
  clk y resetn -> interfaces; clk y enable interno -> almacenamiento.

Contrato de acceso:
  La CPU emite un pulso de un ciclo por solicitud, sin otra solicitud mientras
  la anterior está pendiente. Dirección y selección se mantienen hasta terminar.
  busy sube combinacionalmente con una solicitud válida. En el siguiente flanco
  se accede a la memoria y pending mantiene busy alto; se libera después de un
  flanco adicional. La CPU captura el dato con busy bajo.
  No usar un nivel permanente como solicitud: impediría que busy bajara.
  Escritura tiene prioridad si lectura y escritura llegan simultáneamente.
  cs=0 o dirección fuera de rango: dato cero y solicitud ignorada.
  Las interfaces tienen reset síncrono activo en 0; reset cancela pending.
  El reset NO borra RAM; su contenido inicial es desconocido hasta escribirlo.
  ProgramROM se inicializa con NOP (0x00000013), sobreescrito por INIT_FILE.
  No existe escritura de programa por la interfaz CPU.

Firmware nuevo y separado:
  firmware/asm/hello_world_bram.S
    Programa y texto en ROM interna, pila en RAM interna.
    Envía una vez "Hello World - memoria interna\n" y se queda en halt.
    sp comienza en 0x00011000 (tope exclusivo), marcos de pila de 16 bytes.
    No usa ISR ni habilita MIE.
  firmware/asm/memory_access_bram.S
    Prueba accesos SW/LW, SB/LBU/LB, SH/LHU/LH, bytes vecinos y límites.

Comandos desde femtoRV en ESTA carpeta de trabajo:
  activar_asic                 (en tu terminal habitual)
  make test_memorias           Pruebas unitarias + accesos desde CPU + TXD.
  make sim_memorias            Compila hello_world_bram.S, simula y abre GTKWave.
  make wave_memorias           Abre las ondas ya generadas.

Para generar la simulación sin abrir GTKWave:
  python3 scripts/verify_internal_memories.py --demo-only --waves --output build/memorias

Artefactos propios en build/memorias/: program.elf, program.bin,
program_words.hex (1024 palabras), program.lst, uart.vvp, uart.log e internal_memory.vcd.
No se usa ni se reescribe firmware_flash.hex del flujo SPI.

Las pruebas usan Icarus/vvp del PATH y GNU riscv64-unknown-elf (RV32I + Zicsr).
No requieren modelos spiflash/spiram, no instalan herramientas y no programan placa.
Se conserva la UART original para aislar los cambios de memoria. La simulación
utiliza 25 MHz con la parametrización/divisor UART original; comprueba sus tramas
con el periodo efectivo, NO demuestra todavía 115200 baudios nominales.

ProgramROM y DataRAM describen almacenamiento sintetizable con atributo M9K.
Verificado con Quartus Lite 25.1std para EP4CE10E22C8 en un top aislado de memorias
e interfaces: 8 M9K de 46, 65536 bits útiles, 135 elementos lógicos y 59 registros.
Ese proyecto de comprobación utiliza E/S virtuales: NO es una imagen de placa ni
incluye la CPU/UART. No demuestra cierre temporal de todo FemtoRV.
El top físico se compila con make fpga_compile y se prueba con make sim_fpga.
Incluye CPU, estas memorias, UART, divisor, switches y displays. El generador
fraccional UART se habilita solo para ese SoC. TOP_PLACA.txt describe las vistas,
los modos normal/lento y la carga temporal. Falta probar este nuevo .sof en placa.

Simulacion de estudio a velocidad normal (CPU 25 MHz, sin pausa artificial):
  make sim_cpu_debug_normal
  make wave_cpu_debug
make sim_cpu_debug ejecuta esa misma simulacion y las pruebas de cadencia.
El archivo cpu_debug.vcd se genera con el modo normal. El .sof de estudio
conserva el paso de un segundo, configurado al compilar el proyecto de FPGA.
