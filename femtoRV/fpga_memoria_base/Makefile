QUARTUS_ROOT ?= $(HOME)/altera_lite/25.1std/quartus
BUILD := ../build/memoria_base
CLEAN_ENV := env -u VIRTUAL_ENV -u PYTHONHOME -u PYTHONPATH -u LD_LIBRARY_PATH -u LD_PRELOAD PATH=/usr/local/bin:/usr/bin:/bin
.PHONY: firmware sim compile
firmware:
	/usr/bin/python3 scripts/build_firmware.py --output $(BUILD)
sim:
	/usr/bin/python3 scripts/run_tests.py
compile: firmware
	$(CLEAN_ENV) "$(QUARTUS_ROOT)/bin/quartus_sh" -t quartus/build.tcl

.PHONY: unit benchmark test
unit benchmark:
	/usr/bin/python3 scripts/run_units.py
test: unit sim

.PHONY: vendor
vendor:
	/usr/bin/python3 scripts/run_units.py --vendor

.PHONY: metrics
metrics:
	/usr/bin/python3 scripts/collect_metrics.py
