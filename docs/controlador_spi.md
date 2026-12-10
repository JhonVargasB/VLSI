# Controlador SPI compartido

El diseño inicial tenía controladores separados para Flash y RAM. La integración utiliza una sola máquina de transacciones y tres líneas compartidas: **SCK, MOSI, MISO**. Cada dispositivo conserva su CS. Dos buses independientes requerirían ocho señales; el bus compartido requiere cinco.

![Conexión SPI](imagenes/conexiones/conexiones_sistema.svg)

El CPU presenta `mem_addr`, `mem_wdata`, `mem_wmask` y `mem_rstrb`. El controlador selecciona el dispositivo, desplaza comando y dirección, transfiere datos y libera CS. `mem_busy` incluye la petición inicial y permanece activo durante la transacción; evita que el CPU capture datos antes de recibir la palabra completa.

Las lecturas agrupan cuatro bytes en una palabra little endian. Las escrituras parciales de SRAM usan lectura, combinación según máscara y escritura; la máscara cero no genera transferencia. Los tests recorren las 16 máscaras y divisores 1, 2 y 3, verifican orden de bits, longitud de dirección y exclusión de CS simultáneos.

| Implementación | Flash | SRAM |
|---|---|---|
| Genérica, [Unified_SPI_Controller.v](../femtoRV/OpenLane/src/Unified_SPI_Controller.v) | Lectura con dirección de 24 bits | Cabecera genérica con dirección de 24 bits y secuencia WREN |
| FPGA, `UnifiedSPI23K256.v` | W25Q128: READ `03`, 24 bits de dirección | 23K256: READ `03` / WRITE `02`, **16 bits** de dirección, sin WREN |

El modelo genérico no prueba compatibilidad universal entre memorias. La 23K256 física necesita el formato adaptado y modo secuencial `0x40`. Antes de liberar el CPU, `SRAM23K256Init` escribe WRSR `01 40` y comprueba RDSR `05`. No recorre ni borra su matriz de datos.

La Flash se programa con otro diseño FPGA, `flash_programmer_top`: identifica JEDEC, borra el sector inicial, escribe el firmware y verifica su lectura. En operación normal, el controlador de Flash sólo lee instrucciones. El test de memoria completo es un diagnóstico separado; también existe una prueba ASM ejecutada por el propio CPU.

[Conexiones físicas](conexiones.md) · [Programación de Flash](implementacion_fpga.md).
