# FemtoRV memoria V5

Banco síncrono 32×32, 1RW, como V3. Pila y variables independientes de 16×32 (64 B) en registros con CE por palabra.

Parte de `0fd1554e6b5d7c832c81f12f2c9b65e7e854ad55` sin depender de las otras ramas. Conserva el cargador de Flash W25Q128FV, la calculadora RX/TX IRQ, UART 115200, PLL 22,5 MHz, reset, displays y pines de la placa EP4CE10E22C8. **No cargado en hardware.**

[Comparación completa](../../docs/MEMORIAS_COMPARACION.md), [referencias y procedencia](../../docs/MEMORIAS_REFERENCIAS.md), [conexiones](../../docs/CONEXIONES_FPGA.md), [ensamblador](firmware/calculator_uart_irq.S).

## Memorias y latencia

Pila en ventana `0x0001xxxx`, 64 B, `sp=0x00010040`. Variables en ventana `0x0041xxxx`, 64 B. Buzón RX/TX en offsets 0, 4 y 8; buffer decimal en offset 0x20, ocho palabras como máximo, hasta 0x3F. Pila máxima verificada 32 B. El linker declara FLASH/STACK/VARIABLES y comprueba capacidades.

La memoria entrega una lectura síncrona: petición en EXECUTE, dato capturado en WAIT_ALU_OR_MEM, sin busy adicional. El índice es address[5:2]; como en la referencia, el resto de la ventana produce alias. Se usa escritura por palabra completa. No se añaden máscaras parciales ni protección de límites inexistente en la referencia.

En V3/V5, WAIT_INSTR solicita rs1, READ_RS2 captura rs1 y solicita rs2, READ_DONE captura rs2. V4 solicita ambos en WAIT_INSTR y los captura en READ_DONE. Base captura ambos operandos directamente en WAIT_INSTR. x0 se devuelve como cero en los modelos síncronos y se inhiben sus escrituras. Los otros registros/memorias no se inicializan masivamente para no impedir el mapeo en RAM.

Las observaciones de registros usan diez sombras de writeback, sin lecturas extras de SRAM. El ancho de debug_state es de seis bits. Este costo de observación también se incluye en la base de comparación.

## FPGA

En las variantes síncronas, `M9KMacros.v` selecciona primitivas explícitas con FPGA_M9K durante Quartus y modelos síncronos de igual latencia en simulación. SINGLE_PORT para 1RW; BIDIR_DUAL_PORT, con escritura B deshabilitada, para 1RW+1R. Un banco V4 de 32 bits necesita dos M9K por el ancho físico True Dual Port. V5 usa un único reloj global con CE; no genera relojes con LUT.

Resultado del Fitter: 5411 LE, 2796 registros, 1 M9K. Evidencia: `evidencia/fitter_ram.json`, `quartus_fitter.txt` y `quartus_timing.txt`.

## Pruebas y compilación

```bash
make unit         # operandos, dependencias, x0, cargas, retorno y memorias pequeñas
make sim          # 12 operaciones de calculadora con RX/TX IRQ y scoreboard ISR
make test         # ambas anteriores
make compile      # Quartus, verifica márgenes y cobertura temporal
make metrics      # genera build/memoria_*/metrics.json
```

Desde la raíz del repositorio, `make test_referencia` ejecuta las regresiones anteriores. Las pruebas con la biblioteca altsyncram necesitan Icarus 14 y Quartus instalado:

```bash
# Con OSS CAD Suite ya activado:
export QUARTUS_ROOT="$HOME/altera_lite/25.1std/quartus"
make vendor
```

Se preserva el protocolo de un carácter seguido de su eco; el receptor no tiene FIFO. El cliente Pico base es compatible y `pico/Prueba01/probar_variantes.py` automatiza las doce expresiones cuando se decida programar la placa. La división es entera, por ejemplo 7/2 devuelve 3. La calculadora acepta operandos 0..9999 y sigue atendiendo operaciones después de un error.

No se requiere OpenRAM instalado ni una macro Sky130 para compilar en FPGA. Las rutas .sof y los comandos futuros de programación están en la comparación; no se han ejecutado.
