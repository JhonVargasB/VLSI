.DEFAULT_GOAL := sim
SHELL := /bin/bash
.DELETE_ON_ERROR:

ORIGINAL := $(abspath ../original)
SRC := $(ORIGINAL)/src
IVERILOG ?= /usr/bin/iverilog
VVP ?= /usr/bin/vvp
GTKWAVE ?= gtkwave
PYTHON ?= python3
CROSS ?= riscv64-unknown-elf-
CLOCK_HZ ?= 27000000
SIM_US ?= 1000
SHIFT ?= 0
PROGRAMA ?= hello_uart
BUILD := build/$(PROGRAMA)_$(if $(filter 1,$(SHIFT)),compensada,normal)_$(CLOCK_HZ)
RTL := $(addprefix $(SRC)/,femto.v femtorv32_quark.v perip_uart.v uart.v MappedSPIFlash.v MappedSPIRAM.v)

.PHONY: sim sim_only sim_compensada comprobar_script wave verificar firmware ayuda clean
sim: sim_only
	$(MAKE) wave

sim_only: verificar firmware
	$(IVERILOG) -g2012 -s femto_TB -Pfemto_TB.CLOCK_HZ=$(CLOCK_HZ) -Pfemto_TB.SIM_US=$(SIM_US) -o $(BUILD)/simulacion.vvp sim/femto_TB.v sim/SpiMemory.v $(RTL)
	cd $(BUILD) && $(VVP) simulacion.vvp +firmware=programa.hex
	$(PYTHON) sim/verificar_vista.py $(BUILD)/femto_TB.vcd test_femto2.gtkw
	$(PYTHON) ../verificar_original.py
	@echo "Ondas: $(BUILD)/femto_TB.vcd (fin de simulación; no implica ejecución correcta)."

sim_compensada:
	$(MAKE) sim SHIFT=1

comprobar_script: verificar firmware
	$(PYTHON) sim/comprobar_script.py $(BUILD) --iverilog $(IVERILOG) --vvp $(VVP)

wave:
	test -f $(BUILD)/femto_TB.vcd
	$(GTKWAVE) $(BUILD)/femto_TB.vcd test_femto2.gtkw

verificar:
	$(PYTHON) ../verificar_original.py
	@test '$(SHIFT)' = 0 -o '$(SHIFT)' = 1

firmware:
	mkdir -p $(BUILD)
	$(CROSS)as -march=rv32i -mabi=ilp32 firmware/$(PROGRAMA).S -o $(BUILD)/programa.o
	$(CROSS)ld -m elf32lriscv --no-relax -T firmware/flash.ld -o $(BUILD)/programa.elf $(BUILD)/programa.o
	$(CROSS)objcopy -O binary $(BUILD)/programa.elf $(BUILD)/programa.bin
	$(CROSS)objdump -d $(BUILD)/programa.elf > $(BUILD)/programa.lst
	$(PYTHON) sim/preparar_imagen.py $(BUILD)/programa.bin $(BUILD) --shift $(SHIFT)

ayuda:
	@echo 'make sim                  Simula sin compensación y abre GTKWave.'
	@echo 'make sim_compensada       Desplaza la imagen 1 bit a derecha, simula y abre GTKWave.'
	@echo 'make sim_only             Simula sin abrir ventanas.'
	@echo 'make sim_only SHIFT=1     Prueba la imagen compensada sin abrir ventanas.'
	@echo 'make comprobar_script    Compara lecturas Flash con y sin Python, en las tres fases.'
	@echo 'make wave [SHIFT=1]       Abre las ondas ya generadas para ese modo.'
	@echo 'make sim PROGRAMA=aprendizaje  Programa corto de registros.'
	@echo 'Parámetros: CLOCK_HZ=27000000 SIM_US=1000; fuentes siempre de ../original/src.'

clean:
	rm -rf -- build
