.DEFAULT_GOAL := ayuda
SHELL := /bin/bash
IVERILOG ?= /usr/bin/iverilog
VVP ?= /usr/bin/vvp
GTKWAVE ?= gtkwave
CROSS ?= riscv64-unknown-elf-
PROGRAMA ?= uart_full_demo
BUILD := build/$(PROGRAMA)
SOURCES := femto_TB.v OpenLane/src/femto.v OpenLane/src/femtorv32_quark_un_irq.v OpenLane/src/perip_uart.v OpenLane/src/uart.v OpenLane/src/perip_mult.v OpenLane/src/mult.v OpenLane/src/bram.v OpenLane/src/MappedSPIFlash.v OpenLane/src/MappedSPIRAM.v cores/sim_spi_flash/spiflash.v cores/sim_spi_ram/spiram.v
.PHONY: ayuda firmware sim sim_only wave test sim_instrucciones wave_instrucciones
ayuda:
	@echo 'make test: regresión UART (no valida IRQ ni baud nominal).'
	@echo 'make sim: ensambla, simula y abre GTKWave. make sim_only: sin ventana.'
	@echo 'make sim_instrucciones: usa aprendizaje.S. make wave: ondas ya generadas.'
firmware:
	mkdir -p $(BUILD)
	$(CROSS)as -march=rv32i_zicsr -mabi=ilp32 firmware/asm/$(PROGRAMA).S -o $(BUILD)/programa.o
	$(CROSS)as -march=rv32i -mabi=ilp32 firmware/asm/putchar.S -o $(BUILD)/putchar.o
	$(CROSS)ld -m elf32lriscv -T firmware/asm/bram.ld -o $(BUILD)/programa.elf $(BUILD)/programa.o $(BUILD)/putchar.o
	$(CROSS)objcopy -O verilog $(BUILD)/programa.elf $(BUILD)/programa.hex
	$(CROSS)objdump -d $(BUILD)/programa.elf > $(BUILD)/programa.lst
sim_only: firmware
	$(IVERILOG) -g2012 -s femto_TB -DBENCH -DSIM -DPASSTHROUGH_PLL -DBOARD_FREQ=27 -DCPU_FREQ=27 -o $(BUILD)/sim.vvp $(SOURCES)
	cd $(BUILD) && $(VVP) sim.vvp +firmware=programa.hex
sim: sim_only
	$(MAKE) wave
wave:
	test -f $(BUILD)/femto_TB.vcd
	$(GTKWAVE) $(BUILD)/femto_TB.vcd test_femto2.gtkw
test:
	python3 scripts/verify_cpu_uart.py --iverilog $(IVERILOG) --vvp $(VVP)
sim_instrucciones:
	$(MAKE) sim PROGRAMA=aprendizaje
wave_instrucciones:
	$(MAKE) wave PROGRAMA=aprendizaje
