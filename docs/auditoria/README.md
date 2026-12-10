# Auditoría previa a la reorganización

Punto de partida: main@1505532. El inventario JSON registra el árbol, las ramas y las diferencias con los avances locales ya probados.

- Se conserva main y todas las ramas históricas.
- OpenLane y la integración genérica mantienen sus rutas para conservar sus dependencias.
- Las cuatro versiones FPGA pasan a fpga_base, fpga_v3, fpga_v4 y fpga_v5.
- El antiguo sistema con RAM interna se conserva como experimental.
- Los valores de área anteriores incluían el test RTL de SRAM. La comparación nueva debe regenerarse sin ese bloque.
- El firmware depende del mapa de cada versión; mezclarlo con otro .sof reproduce el carácter UART sobrante. Se conserva esa regresión como caso negativo.
- Los mecanismos CSR del CPU son previos. La mejora individual es el periférico UART con IRQ RX/TX y su integración.

Las diferencias funcionales ya desarrolladas se incorporan separadamente del movimiento de carpetas. No se cambia la arquitectura para reorganizarla.
