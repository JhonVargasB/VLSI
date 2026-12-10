# Vistas GTKWave

Desde esta carpeta de implementación: `make sim_gtkwave` y `make wave`. `make wave_programmer` y `make wave_ram` abren vistas del mismo FST con otros grupos. Las ondas se generan en `../build/` y no se versionan.

Desde la raíz: `make sim VARIANTE=base` (o v3/v4/v5) también comprueba que todas las señales de las tres vistas existan en la captura. [Simulación](../../../docs/simulacion.md).
