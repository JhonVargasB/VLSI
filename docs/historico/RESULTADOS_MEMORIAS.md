> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# V3, V4 y V5 integradas con SPI externo

No se ha programado la FPGA. Se mantiene intacto el sistema base fpga_base y las ramas anteriores.

| Variante | LE | Registros | M9K | Slack mínimo ns | Ciclos operandos | Ciclos 12 operaciones |
|---|---:|---:|---:|---:|---:|---:|
| V3 | 2885 | 1258 | 1 | 0.186 | 640 | 5167749 |
| V4 | 3027 | 1258 | 4 | 0.186 | 512 | 4428308 |
| V5 | 4242 | 2346 | 1 | 0.186 | 640 | 4444861 |

Recursos y slack: informes Quartus. Ciclos: simulación con CPU 22,5 MHz, Flash SPI y UART 115200. Las operaciones se miden desde antes de enviar el primer carácter hasta el prompt de respuesta. No son mediciones físicas.

V3: banco síncrono 1RW, pila y variables en 23K256 externa. V4: banco 1RW+1R, pila y variables internas 32x32 en M9K. V5: banco 1RW, pila y variables internas 16x32 en registros CE. V4/V5 conservan la 23K256 como memoria adicional en 0x00020000 y la comprueban con SW/LW al arrancar.

Cada variante tiene carpeta fpga_v3, fpga_v4 o fpga_v5. Desde su carpeta: make wave abre la captura ya generada; make sim_gtkwave regenera las ondas; make test_cpu y make test_cpu_vendor prueban CPU/memorias. make compile_programmer y make compile_system regeneran los .sof.

Antes de ejecutar una variante en placa: cargar flash_programmer_vN.sof, esperar FLASH READY y después cargar fpga_base_vN.sof. Se conservan los pines físicos del sistema base. No intercambiar los programas de Flash de las variantes.

Las simulaciones integradas verifican 12 operaciones, eco UART, IRQ RX/TX, restauración durante ISR y tráfico real en las memorias. En simulación se acorta sólo el test inicial de SRAM a 32 palabras; el hardware mantiene 8192. La prueba autónoma completa de 32KiB está en el sistema base.

Nota sobre los logs: PEAK_STACK_BYTES de V4/V5 incluye el valor transitorio de sp durante su inicialización LUI/ADDI; no representa el uso real de pila y no se usa en la comparación. Las pruebas de límites y restauración de ISR se verifican por separado.
