# Antecedentes experimentales

`fpga_uart_calculator/` conserva la integración anterior con RAM interna y programador incorporado. No es la arquitectura Base de la comparación actual.

Las ramas `desarrollo/cpu-irq`, `fpga/cyclone-iv`, `historial/cpu-nueva` y `referencia/chip-original` conservan etapas de desarrollo y referencia. Las ramas `memoria/v3-1rw`, `memoria/v4-1rw1r` y `memoria/v5-registros` mantienen la evaluación original. No se eliminan ni se reescriben.

Las cuatro implementaciones vigentes están en [la portada](../README.md). El [inventario inicial](../docs/auditoria/inventario_inicial.json) registra los commits y fuentes de partida; la [documentación histórica](../docs/historico) conserva las notas anteriores.

`ondas/test_femto.gtkw` conserva una vista anterior a los bancos actuales; no es un target de simulación vigente. Las vistas activas se verifican contra sus capturas generadas.
