> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# Conexiones de la FPGA y la Raspberry Pi Pico

Configuración utilizada en la prueba física de la calculadora UART. Las asignaciones están en [pins.tcl](../../experimental/fpga_uart_calculator/quartus/pins.tcl); se verificaron también en el informe `.pin` generado por Quartus.

## Placa y configuración

| Elemento | Configuración utilizada |
|---|---|
| Placa | RZ301, documentación/esquema V2.5 |
| FPGA | Altera Cyclone IV E, EP4CE10E22C8, encapsulado de 144 pines |
| Oscilador de placa | 50 MHz, pin FPGA 23 |
| Reloj CPU y UART | PLL: 50 MHz × 9 / 20 = 22,5 MHz |
| Programación | USB-Blaster, JTAG; dispositivo detectado 020F10DD |
| Herramienta utilizada | Quartus Prime Lite 25.1std.0.1129, soporte Cyclone IV |
| Estándar de E/S | 3.3-V LVTTL |
| Memoria de programa | W25Q128FVSQ externa, JEDEC EF4018 |
| RAM de datos | 4 KiB internos: 0x00010000–0x00010FFF; sp inicial 0x00011000 |

Los números «FPGA74», «FPGA76», etc. identifican terminales del encapsulado. «P2 pin12» identifica un contacto del conector de expansión de la placa. «GP0» identifica el GPIO de la Pico; no es su número de contacto físico.

## UART FPGA ↔ Pico

| Dirección | Señal FPGA | Pin FPGA | Contacto RZ301 | Raspberry Pi Pico H |
|---|---|---|---|---|
| Pico → FPGA | uart_rx | 74 | P2 pin 12 | GP0 / UART0 TX, pin físico 1 |
| FPGA → Pico | uart_tx | 76 | P2 pin 10 | GP1 / UART0 RX, pin físico 2 |
| Común | GND | Masa de placa | P2 pin 5 o 6 | GND, por ejemplo pin físico 3 |

UART a 115200 baudios, 8 bits, sin paridad, un bit de parada. La consola del usuario va por USB de la Pico; el enlace de la Pico con la FPGA va por GP0/GP1. Las señales son de 3,3 V y se conectan directamente: este cableado no utiliza DB9 ni MAX3232. La Pico puede permanecer alimentada por USB; se comparte GND.

FPGA74/P2-12 era CS de RAM SPI en la variante anterior. En esta versión se reutiliza como entrada RX y se elimina aquella salida CS. No conectar una RAM SPI a ese contacto. FPGA76/P2-10 está compartido con una señal de SDRAM de la placa; este diseño no utiliza esa SDRAM. FPGA115, asignado a RX en otras variantes, no se utiliza aquí.

## Flash W25Q128FVSQ externa

| Señal | Sentido respecto a FPGA | Pin FPGA | Contacto RZ301 | Pin del chip Flash SOIC-8 |
|---|---|---|---|---|
| spi_cs_flash_n | Salida | 83 | P2 pin 7 | 1, /CS |
| spi_miso | Entrada | 75 | P2 pin 11 | 2, DO / IO1 |
| spi_mosi | Salida | 77 | P2 pin 9 | 5, DI / IO0 |
| spi_sck | Salida | 80 | P2 pin 8 | 6, CLK |
| VCC 3,3 V | Alimentación | — | P2 pin 3 o 4 | 8, VCC |
| GND | Masa común | — | P2 pin 5 o 6 | 4, GND |
| /WP / IO2 | Mantener alto | — | 3,3 V | 3 |
| /HOLD / IO3 | Mantener alto | — | 3,3 V | 7 |

La numeración del chip se interpreta desde su marca de pin 1. Los contactos P2 pin1/pin2 son de 5 V y no forman parte de esta conexión de 3,3 V. Si se utiliza un módulo adaptador, seguir los nombres de sus señales; su conector no tiene por qué repetir la numeración SOIC-8.

El cargador usa SPI modo 0 a 703,125 kHz, comprueba JEDEC y compara la imagen. Si difiere, borra el primer sector de 4 KiB, programa y verifica el firmware, y libera el CPU. Si coincide, evita la reprogramación. Durante ejecución, Unified_SPI_Controller lee la Flash a 5,625 MHz. La Pico no controla directamente ese bus SPI en esta prueba.

## Reloj de observación y analizador

| Señal | Pin FPGA | Contacto | Frecuencia |
|---|---|---|---|
| debug_clk | 99 | P3 pin 12 | 703,125 kHz, reloj CPU dividido entre 32 |

El pin99 no muestra directamente el reloj del CPU ni el SCK del controlador de ejecución. Un analizador de 24 MS/s sirve para observar la UART y este reloj de observación. Para SPI a 5,625 MHz ofrece aproximadamente 4,27 muestras por período; no mide con precisión los márgenes temporales. No permite reconstruir de forma fiable el reloj CPU de 22,5 MHz.

## Controles, indicadores y display

Todos estos pines pertenecen a componentes ya montados en la placa; no necesitan cables hacia la Pico.

| Puerto del top | Pines FPGA, en orden de índice | Función |
|---|---|---|
| reset_n | 25 | Reset global activo en 0 |
| switch_n[3:0] | [0]=88, [1]=89, [2]=90, [3]=91 | Selección de vista, entradas activas en 0 |
| led_n[3:0] | [0]=84, [1]=85, [2]=86, [3]=87 | LED1..4, activos en 0 |
| segment_n[7:0] | [0]=128, [1]=121, [2]=125, [3]=129, [4]=132, [5]=126, [6]=124, [7]=127 | Líneas de segmentos, activas en 0 |
| digit_n[3:0] | [0]=133, [1]=135, [2]=136, [3]=137 | Selección de los cuatro dígitos, activa en 0 |

El cuarto selector, FPGA91/KEY4, también inyecta una petición externa sincronizada. Es entrada y no debe usarse como salida de reloj. La IRQ UART y esta petición se combinan internamente por OR hacia interrupt_request del CPU; no se requiere un cable externo de interrupción entre la Pico y la FPGA.

LED1 indica CPU activo; LED2 actividad TX; LED3 operación correcta; LED4 error de cargador o de operación. Vista 0 del display: PC bajo; vista 7: último resultado en hexadecimal de 16 bits; vista 9: contador IRQ; vista A: sp. Por ejemplo, 15 se ve como 000F y -5 como FFFB. UART imprime el resultado decimal completo aunque supere los cuatro dígitos del display.

## Prueba

1. Conectar Flash, UART y GND según estas tablas; mantener desconectada la RAM SPI.
2. Compilar y configurar `uart_calculator_irq.sof` por USB-Blaster en Quartus Programmer, modo JTAG.
3. Ejecutar `pico/Prueba01/main.py` desde MicroPico o subirlo como `/main.py`.
4. Esperar «FPGA conectada» e introducir una operación, por ejemplo `12+3`.

El cliente confirma por eco cada carácter antes de transmitir el siguiente. No enviar una línea completa sin esa espera: el receptor actual tiene un byte de almacenamiento y no una FIFO.
