> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# Integración genérica de referencia: IRQ y SPI compartido

La versión principal de placa es ahora la [calculadora RX/TX](../../experimental/fpga_uart_calculator/README.md), con [cableado propio](CONEXIONES_FPGA.md). Esta guía conserva la integración genérica anterior y sus límites; `make test_referencia` ejecuta sus pruebas.

## Fuentes activas

- `femtoRV/OpenLane/src/femto.v`: top `femto` y wrapper `tt_um_femto`.
- `femtorv32_quark_un_irq.v`: CPU de `desarrollo/cpu-irq`, sin cambios internos.
- `perip_uart_irq.v`: nuevo módulo `peripheral_uart_irq`, derivado de `perip_uart.v`.
- `Unified_SPI_Controller.v`: copia exacta de la última entrega local `Unified_SPI_Controller(2).v`.
- `uart.v`: motor UART anterior, sin cambios.

El Makefile compila esta lista explícitamente. Los controladores separados y los bancos antiguos se conservan como referencia; no son las fuentes activas. Las simulaciones históricas se ejecutan desde su rama, pues sus tops y puertos son distintos.

## Interrupciones

La conexión interna es `cpu_irq = uart_irq | external_irq_pulse`. El CPU recibe ese resultado en su puerto `interrupt_request`.

`uart_irq` dura un ciclo de `clk` al bajar `tx_busy`: transmisión terminada. Se conserva la consulta del estado por software en `d_out[9]`, pero la demostración nueva no hace polling. No se conecta directamente el nivel de busy porque solicitaría atención durante la transmisión. La IRQ queda activa para cada transmisión; no se añadió un registro de máscaras.

La entrada externa del top se sigue llamando `interrupt_request`. Pasa por dos registros de sincronización y un detector de flanco ascendente. Una entrada mantenida en 1 genera una petición; debe bajar antes de generar otra. Mantener cada nivel al menos tres ciclos permite su captura; pulsos externos cortos necesitan extensión en la fuente. Una petición que ya esté alta al salir de reset también se detecta.

La OR no codifica el origen. Ambas fuentes comparten `mtvec`; el programa debe conocer la operación en curso o consultar el estado disponible. Los eventos simultáneos pueden agruparse en una sola petición. El sticky del CPU conserva un bit pendiente, no un contador de eventos. No se implementan prioridades, PLIC ni identificación de fuente.

El wrapper utiliza `ui_in[3]` para la petición externa. La IRQ UART no requiere un pin nuevo. Este RTL modifica la futura implementación FPGA/ASIC; no cambia las conexiones del chip ya fabricado.

## SPI compartido

Antes había un controlador y cuatro señales SPI por memoria. Ahora un único controlador secuencia ambas memorias y utiliza cinco señales: `spi_sck`, `spi_mosi`, `spi_miso`, `spi_cs_flash_n`, `spi_cs_ram_n`. Los dispositivos comparten SCK/MOSI/MISO y cada uno tiene su CS activo en 0. Sus salidas MISO deben quedar en alta impedancia mientras estén deseleccionados.

El protocolo es modo 0: SCK en reposo bajo, MOSI se prepara antes del flanco ascendente y el controlador captura MISO en ese flanco. SCK sólo cambia durante la transferencia. Se transmiten comando y dirección de 24 bits, luego 32 bits de datos. READ usa `03`; WRITE a RAM usa `02`, precedido de una transacción `06` (WREN). SRAM que no requieren WREN deben tolerarlo como comando no operativo; comprobar el dispositivo concreto. La frecuencia SCK es `clk / (2 * SPI_CLK_DIV)`; el contador original limita el parámetro a 1–16.

`mem_busy` se activa desde la petición, antes de que avance la FSM, y conecta tanto a `mem_rbusy` como a `mem_wbusy` del CPU. La respuesta UART se selecciona en el mux de lectura; no pasa por SPI.

| Dirección CPU | Selección | Dirección serial |
|---|---|---|
| `0x0000xxxx` | Flash, `cs[0]` | `{mem_address[23:2], 2'b00}` |
| `0x0001xxxx` | RAM, `cs[6]` | `{8'h00, mem_address[15:2], 2'b00}` |
| `0x0040xxxx` | UART, `cs[5]` | Sin transferencia SPI |
| Otras regiones | Flash por defecto | `{mem_address[23:2], 2'b00}` |

La tabla describe el decodificador literal, no un mapa de Flash completamente poblado: la ventana RAM y UART interrumpen el alias de Flash. La ventana RAM permite 64 KiB aunque el componente sea mayor. Las direcciones se alinean a palabra y los bytes se reordenan a little-endian para el CPU.

### Límites conservados de la entrega SPI

- `mem_wmask` sólo se reduce con OR: cualquier escritura activa escribe **cuatro bytes**. `sw` funciona en las pruebas; `sb/sh` pueden sobrescribir los bytes vecinos. No se ha corregido ese comportamiento en esta integración, para mantener identificable la versión final recibida.
- No programa ni borra Flash; sólo la lee. Las escrituras se habilitan únicamente para RAM.
- Requiere dirección serial de 24 bits. La **23K256**, con dirección de 16 bits y configuración de modo propia, requiere adaptación; no es intercambiable directamente. La simulación representa RAM secuencial de 24 bits, no certifica un componente físico.
- Se mantiene el motor UART histórico. A 27 MHz, con el parámetro 115200, su divisor produce 208 ciclos por bit (aproximadamente 129808 baud). La prueba usa esa cadencia efectiva y no certifica 115200 nominal ni recepción UART.

## Puertos del wrapper

| Puerto | Uso |
|---|---|
| `ui_in[0]` | MISO compartido |
| `ui_in[2]` | UART RX |
| `ui_in[3]` | Interrupción externa |
| `uo_out[0]` | MOSI compartido |
| `uo_out[1]` | SCK compartido |
| `uo_out[2]` | CS Flash |
| `uo_out[3]` | CS RAM |
| `uo_out[4]` | Memoria SPI ocupada |
| `uo_out[5]` | Dirección CPU selecciona RAM |
| `uo_out[6]` | LED del periférico UART |
| `uo_out[7]` | UART TX |

Este mapa no es una asignación de pines Quartus para la placa RZ301. La rama FPGA conserva sus restricciones y memorias internas; se necesita adaptar su top antes de cargar esta variante con memorias externas.

## Ejecución

Requisitos: GNU Make, Icarus Verilog, binutils RISC-V; GTKWave para visualizar, Yosys para comprobar la jerarquía.

```bash
make test       # SPI + CPU/IRQ con verificación automática
make sim        # misma integración, luego GTKWave agrupado
make sim_only   # sin ventana
make lint       # jerarquía RTL y procesos con Yosys
```

Los comandos funcionan desde la raíz o desde `femtoRV/`. El firmware de esta prueba es `uart_irq_demo.S`: configura pila y CSR, transmite H, transmite I al atender la primera IRQ y permanece en un bucle. Las siguientes IRQ incrementan `s2`. No lee continuamente el estado UART. El banco inyecta dos solicitudes externas y comprueba el retorno y el valor final de la pila. El único contador compartido no permite identificar una fuente arbitraria: es una demostración con secuencia conocida.

`uart_full_demo.S` se conserva; sus comandos anteriores están en `desarrollo/cpu-irq`. El banco de integración verifica `uart_irq_demo.S` y la variante `uart_irq_work_demo.S`; otros programas requieren ajustar sus expectativas.

El diagrama original conservado muestra la arquitectura de referencia con controladores separados. No representa el nuevo bus compartido ni la OR de esta integración.

## Prueba de cálculo durante la transmisión

`uart_irq_work_demo.S` conserva la prueba anterior y sustituye la espera inicial por una suma finita de 1 a 32. `s0/x8` lleva la iteración, `s1/x9` acumula el resultado y `s4/x20` indica el fin. Se usa además `t0=0x1357` para comprobar que la ISR lo restaura y `t2=t0+s1` como resultado auxiliar. No cambia el RTL del sistema.

```bash
make test_work  # verifica resultados y concurrencia con TX
make sim_work   # ejecuta la prueba y abre sus ondas
```

La variante de trabajo transmite `Hola mundo\n` desde Flash, carácter a carácter mediante la ISR, hasta encontrar el terminador cero. Se verificaron sus 11 bytes y 11 IRQ de fin de TX, además de dos peticiones externas después del mensaje. Se comprobaron 32 actualizaciones correctas de la suma, resultado 528 y auxiliar `0x1567`. Una actualización de la suma ocurrió con TX ocupado durante H; 29 ocurrieron después de un retorno de interrupción. Estas cifras corresponden al divisor UART y al acceso a instrucciones SPI de esta simulación; no son una medición de aceleración frente a polling. La ISR con pila SPI puede ocupar toda la transmisión de algunos caracteres, por lo que no se exige cálculo fuera de la ISR durante cada byte.

El comando `make sim_work` utiliza `test_femto2.gtkw`, conservando el orden CPU, MAPPED/FLASH, MAPPED/RAM y MAPPED/UART del perfil anterior, colores y alias. Las rutas se adaptan al controlador compartido; se añaden las secciones INTERRUPCIONES y CALCULO EN PARALELO. Todas sus señales se comprobaron contra el VCD generado. GTKWave incluye `s0_x8`, `s1_x9`, `s4_x20`, `t0_x5`, `t2_x7` y las señales de interrupción. Al terminar el cálculo el programa vuelve a un bucle de espera, pues esta variante sólo demuestra trabajo finito intercalado.
