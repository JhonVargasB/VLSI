QUARTUS_ROOT ?= /opt/intelFPGA_lite/quartus
CLEAN_ENV := env -u VIRTUAL_ENV -u PYTHONHOME -u PYTHONPATH -u LD_LIBRARY_PATH -u LD_PRELOAD PATH=/usr/local/bin:/usr/bin:/bin
.PHONY: firmware compile compile_probe compile_programmer compile_system sim sim_probe sim_system unit
firmware:
	/usr/bin/python3 scripts/build_firmware.py --output ../build/fpga_v5
compile: compile_probe compile_programmer compile_system
compile_probe:
	$(CLEAN_ENV) FEMTO23_TARGET=probe "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl
compile_programmer: firmware
	$(CLEAN_ENV) FEMTO23_TARGET=programmer "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl
compile_system:
	$(CLEAN_ENV) FEMTO23_TARGET=system "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl
sim:
	/usr/bin/python3 scripts/run_tests.py
sim_probe:
	/usr/bin/python3 scripts/run_tests.py --target probe
sim_system:
	/usr/bin/python3 scripts/run_tests.py --target system
unit:
	/usr/bin/python3 scripts/run_tests.py --target unit

# Same simulation, three GTKWave views. FST avoids a very large VCD.
GTK_SIM := ../build/fpga_v5/sim
.PHONY: sim_gtkwave wave wave_programmer wave_ram
sim_gtkwave:
	/usr/bin/python3 scripts/run_tests.py --target system --waves
wave:
	@test -s $(GTK_SIM)/calculator.fst || { echo "Primero ejecuta make sim_gtkwave"; exit 1; }
	gtkwave $(GTK_SIM)/calculator.fst gtkwave/calculadora.gtkw
wave_programmer:
	@test -s $(GTK_SIM)/calculator.fst || { echo "Primero ejecuta make sim_gtkwave"; exit 1; }
	gtkwave $(GTK_SIM)/calculator.fst gtkwave/programador_flash.gtkw
wave_ram:
	@test -s $(GTK_SIM)/calculator.fst || { echo "Primero ejecuta make sim_gtkwave"; exit 1; }
	gtkwave $(GTK_SIM)/calculator.fst gtkwave/prueba_ram.gtkw

.PHONY: test_cpu test_cpu_vendor
test_cpu:
	/usr/bin/python3 scripts/run_units.py
test_cpu_vendor:
	/usr/bin/python3 scripts/run_units.py --vendor

.PHONY: sim_repetidas
sim_repetidas:
	/usr/bin/python3 scripts/repeated_operations.py

.PHONY: compile_ram_test
compile_ram_test:
	/usr/bin/python3 scripts/build_firmware.py --source ram_test --output ../build/fpga_v5/ram_test
	$(CLEAN_ENV) FEMTO23_TARGET=programmer_test "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl

.PHONY: sim_ram_asm
sim_ram_asm:
	/usr/bin/python3 scripts/test_ram_asm.py

.PHONY: sim_init
sim_init:
	/usr/bin/python3 scripts/test_init.py

.PHONY: wave_operandos
wave_operandos:
	python3 scripts/run_units.py
	gtkwave ../build/fpga_v5/unit/operands.vcd gtkwave/operandos.gtkw
