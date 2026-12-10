> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# Conexiones de la placa RZ301

Cyclone IV EP4CE10E22C8. Todas las señales SPI/UART son de 3,3 V. Mantener GND común.

## Sistema completo

![Pico, FPGA, Flash y SRAM con bus SPI compartido](../imagenes/conexiones/conexiones_sistema.svg)

| Señal | Pin FPGA | Conector |
|---|---:|---|
| CS Flash | 83 | P2-7 |
| SCK compartido | 80 | P2-8 |
| MOSI compartido | 77 | P2-9 |
| UART TX a Pico GP1 | 76 | P2-10 |
| MISO compartido | 75 | P2-11 |
| UART RX desde Pico GP0 | 74 | P2-12 |
| CS SRAM 23K256 | 73 | P2-13 |

W25Q128: /CS→83, CLK→80, DI→77, DO→75, /WP y /HOLD altos. 23K256: /CS→73, SCK→80, SI→77, SO→75, /HOLD alto y pin3 NC. Alimentar ambas a 3,3 V. No conectar juntos sus CS.

## Conexión Flash W25Q128

![Conexión FPGA con Flash SPI](../imagenes/conexiones/conexiones_flash.svg)

## Conexión SRAM 23K256

![Conexión FPGA con SRAM SPI](../imagenes/conexiones/conexiones_sram.svg)

Los diagramas de las memorias muestran únicamente las señales SPI principales y la alimentación. Las conexiones auxiliares de /WP, /HOLD y NC se especifican arriba. Los números indicados corresponden al encapsulado de la FPGA. Los esquemas individuales ilustran la interfaz, no implican que el firmware pueda arrancar sin la Flash.

## Conexión UART

Pico: GP0/TX (pin físico1)→FPGA74; GP1/RX (pin físico2)←FPGA76. La consola va por USB. El cliente espera un eco por carácter.

El programador Flash mantiene la SRAM deseleccionada. El diseño de ejecución configura/prueba SRAM antes de liberar el CPU. El cambio de dueño del bus ocurre con los chips deseleccionados.

Más detalles de la placa y la versión anterior: [CONEXIONES_FPGA.md](CONEXIONES_FPGA.md).

## Diagrama funcional del sistema

![CPU, controlador SPI compartido y UART con interrupciones](../imagenes/arquitectura/sistema_final.png)

El diagrama muestra la conexión funcional de referencia. Los pines físicos están en la tabla superior. Las ventanas y memorias internas de V4/V5 se detallan en sus carpetas.
