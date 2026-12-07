QUARTUS_ROOT ?= $(HOME)/altera_lite/25.1std/quartus
CPU_HZ ?= 8
GTKWAVE ?= gtkwave
QUARTUS_ENV = env -u VIRTUAL_ENV -u PYTHONHOME -u PYTHONPATH -u LD_LIBRARY_PATH -u LD_PRELOAD PATH=/usr/local/bin:/usr/bin:/bin
.PHONY: firmware sim sim_normal wave compile
firmware:
	python3 verify.py --firmware-only
sim:
	python3 verify.py
sim_normal:
	python3 verify.py --normal-only
wave:
	$(GTKWAVE) ../build/cpt_test_clkdiv/cpt_test_clkdiv.vcd sim/signals.gtkw
compile: firmware
	$(QUARTUS_ENV) "$(QUARTUS_ROOT)/bin/quartus_sh" -t build.tcl $(CPU_HZ)
