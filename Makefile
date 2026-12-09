.DEFAULT_GOAL := ayuda
VARIANTE ?= base
VERSIONES := base v3 v4 v5
ifeq ($(filter $(VARIANTE),$(VERSIONES)),)
$(error VARIANTE debe ser base, v3, v4 o v5)
endif
CARPETA := femtoRV/fpga_23k256$(if $(filter base,$(VARIANTE)),,_$(VARIANTE))
.PHONY: ayuda sim wave programador fpga firmware test sim_anterior test_referencia
ayuda:
	@echo 'make sim VARIANTE=v3: simula y genera ondas GTKWave.'
	@echo 'make wave VARIANTE=v3: abre la captura organizada.'
	@echo 'make programador VARIANTE=v3: compila el cargador Flash.'
	@echo 'make fpga VARIANTE=v3: compila el diseño de ejecución.'
	@echo 'VARIANTE: base, v3, v4 o v5. Ningún comando programa hardware.'
sim:
	$(MAKE) -C $(CARPETA) sim_gtkwave
wave:
	$(MAKE) -C $(CARPETA) wave
programador:
	$(MAKE) -C $(CARPETA) compile_programmer
fpga:
	$(MAKE) -C $(CARPETA) compile_system
firmware:
	$(MAKE) -C $(CARPETA) firmware
test:
	$(MAKE) -C $(CARPETA) sim
sim_anterior:
	$(MAKE) -C femtoRV/fpga_uart_calculator sim
test_referencia:
	$(MAKE) -C femtoRV test
