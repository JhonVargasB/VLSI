.DEFAULT_GOAL := help
VARIANTE ?= base
VERSIONES := base v3 v4 v5
ifeq ($(filter $(VARIANTE),$(VERSIONES)),)
$(error VARIANTE debe ser base, v3, v4 o v5)
endif
CARPETA := femtoRV/fpga_$(VARIANTE)
PYTHON ?= python3
.PHONY: check-docs help ayuda setup test test-all sim wave benchmark results firmware programador fpga clean test_referencia
help ayuda:
	@echo 'Simulación: make setup; make test VARIANTE=base|v3|v4|v5; make test-all'
	@echo 'Ondas: make sim VARIANTE=v3; make wave VARIANTE=v3'
	@echo 'Comparación: make benchmark; make results (requiere informes FPGA previos)'
	@echo 'FPGA: make firmware|programador|fpga VARIANTE=v3 QUARTUS_ROOT=/ruta/quartus'
	@echo 'make clean elimina sólo los directorios build generados. No programa hardware.'
setup:
	$(PYTHON) scripts/check_setup.py
test:
	$(PYTHON) scripts/verify.py --variant $(VARIANTE)
test-all:
	$(PYTHON) scripts/verify.py --all
sim:
	$(MAKE) -C $(CARPETA) sim_gtkwave
	$(PYTHON) scripts/check_waves.py --variant $(VARIANTE)
wave:
	$(MAKE) -C $(CARPETA) wave
benchmark:
	$(PYTHON) scripts/benchmark.py
results:
	$(PYTHON) scripts/results.py
firmware:
	$(MAKE) -C $(CARPETA) firmware
programador:
	$(MAKE) -C $(CARPETA) compile_programmer
fpga:
	$(MAKE) -C $(CARPETA) compile_system
test_referencia:
	$(MAKE) -C femtoRV test
clean:
	$(PYTHON) scripts/clean.py

check-docs:
	$(PYTHON) scripts/check_links.py
