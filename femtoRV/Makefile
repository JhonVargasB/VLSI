.DEFAULT_GOAL := ayuda
BUILD_DIR = build
GTKWAVE ?= gtkwave
.PHONY: ayuda
ayuda:
	@echo 'make test_memorias | make sim_fpga | make sim_cpt_test_clkdiv_normal'
	@echo 'make fpga_compile | make cpt_test_clkdiv_compile CPU_HZ=8'
	@echo 'Ver LEEME_VARIANTE.md antes de conectar o programar la placa.'

# Flujo independiente para programa y pila en memorias internas de FPGA.
GTKWAVE ?= gtkwave
.PHONY: test_memorias sim_memorias wave_memorias
test_memorias:
	python3 scripts/verify_internal_memories.py

sim_memorias:
	python3 scripts/verify_internal_memories.py --demo-only --waves --output $(BUILD_DIR)/memorias
	$(MAKE) wave_memorias

wave_memorias:
	$(GTKWAVE) $(BUILD_DIR)/memorias/internal_memory.vcd fpga/sim/internal_memory.gtkw

# Top físico Cyclone IV; separado del flujo SPI y de los testbenches de memoria.
.PHONY: fpga_firmware sim_fpga wave_fpga fpga_compile fpga_devices fpga_program
fpga_firmware:
	$(MAKE) -C fpga firmware
sim_fpga:
	$(MAKE) -C fpga sim
wave_fpga:
	$(MAKE) -C fpga wave
fpga_compile:
	$(MAKE) -C fpga compile
fpga_devices:
	$(MAKE) -C fpga devices
fpga_program:
	$(MAKE) -C fpga program

# Variante basica de estudio, separada de la prueba del enlace UART.
.PHONY: sim_cpu_debug sim_cpu_debug_normal wave_cpu_debug cpu_debug_compile
sim_cpu_debug:
	python3 scripts/verify_cpu_study.py
sim_cpu_debug_normal:
	python3 scripts/verify_cpu_study.py --normal-only
wave_cpu_debug:
	$(GTKWAVE) build/cpu_debug/cpu_debug.vcd fpga/sim/cpu_debug.gtkw
cpu_debug_compile:
	$(MAKE) -C fpga cpu_debug_compile

# Tres bloques con reloj lento REAL del CPU.
.PHONY: sim_cpt_test_clkdiv sim_cpt_test_clkdiv_normal wave_cpt_test_clkdiv cpt_test_clkdiv_compile
sim_cpt_test_clkdiv:
	$(MAKE) -C cpt_test_clkdiv sim
sim_cpt_test_clkdiv_normal:
	$(MAKE) -C cpt_test_clkdiv sim_normal
wave_cpt_test_clkdiv:
	$(MAKE) -C cpt_test_clkdiv wave
cpt_test_clkdiv_compile:
	$(MAKE) -C cpt_test_clkdiv compile
