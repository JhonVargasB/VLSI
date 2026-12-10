# Conexiones FPGA

Placa con Cyclone IV **EP4CE10E22C8**, oscilador de 50 MHz, E/S de 3,3 V y masa común. La PLL entrega 22,5 MHz al SoC. La UART opera a 115200 baudios, 8 bits, sin paridad y un stop.

| Señal | Pin FPGA | Conector | Destino |
|---|---:|---|---|
| Flash CS# | 83 | P2-7 | W25Q128 pin 1 |
| SPI SCK | 80 | P2-8 | Flash pin 6 y SRAM pin 6 |
| SPI MOSI | 77 | P2-9 | Flash pin 5 y SRAM pin 5 |
| UART TX | 76 | P2-10 | Pico GP1/RX, físico 2 |
| SPI MISO | 75 | P2-11 | Flash pin 2 y SRAM pin 2 |
| UART RX | 74 | P2-12 | Pico GP0/TX, físico 1 |
| SRAM CS# | 73 | P2-13 | 23K256 pin 1 |
| Reloj de observación | 99 | Ver conector de la placa | Reloj dividido para analizador |

En ambas memorias: VCC pin 8, GND pin 4, HOLD# pin 7 a 3,3 V. Flash WP# pin 3 a 3,3 V; SRAM pin 3 no conectado según su encapsulado. Verifica la orientación del chip por su marca antes de cablear. Los números FPGA son del encapsulado, no posiciones de conector.

![Flash](imagenes/conexiones/conexiones_flash.svg)
![SRAM](imagenes/conexiones/conexiones_sram.svg)

Las asignaciones completas, incluidos displays, switches, reset y LEDs, están en `quartus/pins.tcl` de cada versión. Esos archivos son la fuente para generar el proyecto Quartus; no se depende de asignaciones manuales anteriores.

![Montaje físico](imagenes/pruebas_fisicas/montaje_fisico.jpeg)

## Pico y analizador

El cliente [pico/Prueba01/main.py](../pico/Prueba01/main.py) recibe una expresión y envía sus caracteres por UART0. Espera el eco de cada byte y termina con LF; Enter en la consola del cliente envía la operación al CPU. El puerto USB sólo conecta la Pico al computador.

El analizador necesita GND común. Asigna en PulseView los canales que estén conectados físicamente a TX/RX: sus números D0…D7 no se deducen del pin FPGA. Las capturas conservadas muestran ambas direcciones y el resultado `9604` para `98*98`.

[Uso del analizador](validacion_fisica.md) · [Programación](implementacion_fpga.md).
