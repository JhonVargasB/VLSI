.DEFAULT_GOAL := ayuda
.PHONY: ayuda test test_calculadora test_referencia sim sim_referencia fpga firmware test_work sim_work sim_only wave lint
ayuda:
	@echo 'make sim: prueba la calculadora UART RX/TX, versión principal.'
	@echo 'make test: calculadora y regresión de referencia.'
	@echo 'make fpga: compila la calculadora con Quartus.'
	@echo 'make sim_referencia: simulación anterior con GTKWave.'
test: test_calculadora test_referencia
sim:
	$(MAKE) -C femtoRV/fpga_memoria_v5 sim
test_calculadora:
	$(MAKE) -C femtoRV/fpga_memoria_v5 test
fpga:
	$(MAKE) -C femtoRV/fpga_memoria_v5 compile
firmware:
	$(MAKE) -C femtoRV/fpga_memoria_v5 firmware
test_referencia:
	$(MAKE) -C femtoRV test
sim_referencia:
	$(MAKE) -C femtoRV sim
test_work sim_work sim_only wave lint:
	$(MAKE) -C femtoRV $@
