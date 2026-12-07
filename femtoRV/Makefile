.DEFAULT_GOAL := ayuda
SHELL := /bin/bash
IVERILOG ?= /usr/bin/iverilog
VVP ?= /usr/bin/vvp
GTKWAVE ?= gtkwave
CROSS ?= riscv64-unknown-elf-
PROGRAMA ?= uart_irq_demo
BUILD := build/$(PROGRAMA)
RTL := OpenLane/src/femto.v OpenLane/src/femtorv32_quark_un_irq.v OpenLane/src/Unified_SPI_Controller.v OpenLane/src/perip_uart_irq.v OpenLane/src/uart.v
.PHONY: ayuda firmware sim sim_only wave test test_spi lint sim_instrucciones wave_instrucciones
ayuda:
	@echo 'make test: prueba SPI e integración CPU + IRQ UART/externa.'
	@echo 'make sim: simula uart_irq_demo y abre GTKWave. make sim_only: sin ventana.'
	@echo 'make lint: comprueba jerarquía sintetizable. Ver docs/INTEGRACION.md.'
firmware:
	mkdir -p $(BUILD)
	$(CROSS)as -march=rv32i_zicsr -mabi=ilp32 firmware/asm/$(PROGRAMA).S -o $(BUILD)/programa.o
	$(CROSS)as -march=rv32i -mabi=ilp32 firmware/asm/putchar.S -o $(BUILD)/putchar.o
	$(CROSS)ld -m elf32lriscv -T firmware/asm/bram.ld -o $(BUILD)/programa.elf $(BUILD)/programa.o $(BUILD)/putchar.o
	$(CROSS)objcopy -O verilog $(BUILD)/programa.elf $(BUILD)/programa.hex
	$(CROSS)objdump -d $(BUILD)/programa.elf > $(BUILD)/programa.lst
sim_only: firmware
	$(IVERILOG) -g2012 -s integration_tb -o $(BUILD)/sim.vvp $(RTL) sim/spi_memory.v sim/integration_tb.v
	cd $(BUILD) && $(VVP) sim.vvp
sim: sim_only
	$(MAKE) wave
wave:
	$(GTKWAVE) $(BUILD)/integration.vcd sim/integration.gtkw
test: test_spi sim_only
test_spi:
	mkdir -p build/tests
	@for div in 1 2 3; do $(IVERILOG) -g2012 -s spi_tb -Pspi_tb.DIV=$$div -o build/tests/spi.vvp OpenLane/src/Unified_SPI_Controller.v sim/spi_memory.v sim/spi_tb.v && $(VVP) build/tests/spi.vvp || exit 1; done
lint:
	yosys -Q -T -p 'read_verilog $(RTL); hierarchy -check -top tt_um_femto; proc; check' > build-lint.log
sim_instrucciones:
	@echo 'La prueba de integración requiere uart_irq_demo. Las simulaciones históricas siguen en desarrollo/cpu-irq.'
wave_instrucciones: wave
