.PHONY: test sim sim_only wave lint ayuda
test sim sim_only wave lint ayuda:
	$(MAKE) -C femtoRV $@
