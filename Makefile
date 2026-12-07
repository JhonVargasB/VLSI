.PHONY: test test_work sim_work sim sim_only wave lint ayuda
test test_work sim_work sim sim_only wave lint ayuda:
	$(MAKE) -C femtoRV $@
