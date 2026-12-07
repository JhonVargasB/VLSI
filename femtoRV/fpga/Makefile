QUARTUS_ROOT ?= $(HOME)/altera_lite/25.1std/quartus
IVERILOG ?= iverilog
VVP ?= vvp
GTKWAVE ?= gtkwave
CPU_HALF_DIV ?= 1
CABLE ?= 1
FIRMWARE ?= hello_world_bram
BUILD := ../build/fpga
QUARTUS_ENV = env -u VIRTUAL_ENV -u PYTHONHOME -u PYTHONPATH -u LD_LIBRARY_PATH -u LD_PRELOAD PATH=/usr/local/bin:/usr/bin:/bin

.PHONY: firmware sim wave compile devices program
firmware:
	mkdir -p $(BUILD)
	riscv64-unknown-elf-as -march=rv32i_zicsr -mabi=ilp32 ../firmware/asm/$(FIRMWARE).S -o $(BUILD)/program.o
	riscv64-unknown-elf-ld -m elf32lriscv -T ../firmware/asm/bram.ld -o $(BUILD)/program.elf $(BUILD)/program.o
	riscv64-unknown-elf-objcopy -O binary $(BUILD)/program.elf $(BUILD)/program.bin
	python3 ../scripts/bin_to_bram.py $(BUILD)/program.bin $(BUILD)/program_words.hex
	riscv64-unknown-elf-objdump -d -M no-aliases $(BUILD)/program.elf > $(BUILD)/program.lst

# Esta prueba verifica específicamente hello_world_bram y el top físico.
sim:
	$(MAKE) firmware FIRMWARE=hello_world_bram
	python3 ../scripts/verify_fpga_top.py --output $(BUILD) --iverilog $(IVERILOG) --vvp $(VVP) --waves

wave:
	$(GTKWAVE) $(BUILD)/fpga_top.vcd sim/fpga_top.gtkw

compile: firmware
	cd quartus && $(QUARTUS_ENV) "$(QUARTUS_ROOT)/bin/quartus_sh" -t fpga_build.tcl $(CPU_HALF_DIV)

devices:
	$(QUARTUS_ENV) "$(QUARTUS_ROOT)/bin/jtagconfig"

# Carga temporal por JTAG. Solo se ejecuta si pides explícitamente este objetivo.
program:
	test -f $(BUILD)/quartus/output_files/fpga_top.sof
	$(QUARTUS_ENV) "$(QUARTUS_ROOT)/bin/quartus_pgm" -m jtag -c "$(CABLE)" -o "p;$(BUILD)/quartus/output_files/fpga_top.sof"

STEP_MS ?= 1000
.PHONY: cpu_debug_compile
cpu_debug_compile:
	python3 ../scripts/verify_cpu_study.py --firmware-only
	cd quartus && $(QUARTUS_ENV) "$(QUARTUS_ROOT)/bin/quartus_sh" -t cpu_debug_build.tcl $(STEP_MS)
