QUARTUS_ROOT ?= $(HOME)/altera_lite/25.1std/quartus
BUILD := ../build/uart_calculator_irq
CLEAN_ENV := env -u VIRTUAL_ENV -u PYTHONHOME -u PYTHONPATH -u LD_LIBRARY_PATH -u LD_PRELOAD PATH=/usr/local/bin:/usr/bin:/bin
.PHONY: firmware sim compile
firmware:
	/usr/bin/python3 scripts/build_firmware.py --output $(BUILD)
sim:
	/usr/bin/python3 scripts/run_tests.py
compile: firmware
	$(CLEAN_ENV) "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl
