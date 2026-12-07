# Pruebas FPGA Cyclone IV y Pico

Se conservan las fuentes, restricciones y pruebas de la variante FPGA. No se mezcló el CPU de desarrollo/cpu-irq con el de esta rama.

Requisitos usados: Icarus Verilog, binutils riscv64-unknown-elf, Python 3 y GTKWave. Quartus Prime Lite 25.1 para compilar; no se programa hardware automáticamente.

```bash
cd femtoRV
make test_memorias
make -C fpga sim
make sim_cpt_test_clkdiv_normal
```

`cpt_test_clkdiv` tiene tres bloques superiores: divisor real de reloj, CPU con memorias y display. No contiene UART. El top `fpga/rtl/fpga_top.v` sí tiene UART y utiliza otra configuración.

```bash
make -C fpga compile CPU_HALF_DIV=1
make cpt_test_clkdiv_compile CPU_HZ=8
```

Abrir en Quartus los proyectos generados bajo `femtoRV/build/`, según LEEME.txt / TOP_PLACA.txt. Los archivos de build se regeneran y no se incluyen. Para simular en un entorno distinto puede indicarse IVERILOG/VVP o las opciones de los scripts.

`pico/Prueba01` conserva el receptor UART y el loopback local. GP1 es la entrada RX y GP0 queda para TX. La conexión física prevista usa TXD lógico de 3,3 V antes del MAX3232 (P1 pin 7), con GND común. El enlace físico FPGA-Pico sigue pendiente de validación; no se afirma que los mensajes ya se reciban en placa.

La carpeta `fpga/rtl/cpu_test_clkdiv/` conserva una copia de trabajo que existía sin commit; el flujo reproducible declarado usa `cpt_test_clkdiv/`. Se conserva para no perder trabajo, no se añaden sus módulos duplicados al mismo conjunto de compilación.
