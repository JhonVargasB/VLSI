# Memorias externas para las pruebas de FPGA

Recomendaciones contrastadas con datasheets el 23 de noviembre de 2026. Son componentes adecuados por interfaz y comandos; comprarlos no elimina los defectos del controlador original. Primero validaremos las compensaciones con la simulación.

| Uso | Componente recomendado | Detalle práctico |
|---|---|---|
| RAM SPI | Microchip **23LC1024-I/P**, 1 Mbit = 128 KiB | PDIP-8 para protoboard. Alimentación de trabajo de 3,3 V. Soporta READ 03, WRITE 02, dirección de 24 bits y modo secuencial por defecto. |
| Flash SPI | Winbond **W25Q32JV**, 32 Mbit = 4 MiB | Versión de 2,7–3,6 V, trabajando a 3,3 V. Comprar preferiblemente módulo con pines o chip SOIC-8 con adaptador del ancho adecuado. READ 03 con dirección de 24 bits. |

La elección de SRAM se deduce del protocolo: la 23LC1024 escribe mediante 02 directamente, sin la secuencia WREN 06 que muchas FRAM necesitan antes de cada escritura. Eso encaja mejor con el controlador congelado. No confundir 23LC1024 con la variante 23A1024 de 1,7–2,2 V. La capacidad física de 128 KiB no implica que el mapa de direcciones de este SoC aproveche toda esa capacidad: su selección de RAM y dirección interna son las del RTL original.

La Flash es para guardar el programa antes de arrancar. Este controlador del chip solo realiza lecturas, por lo que programarla/borrarla requiere un programador o dispositivo externo, por ejemplo la Pico con firmware apropiado. Una imagen compensada se programa como bytes preparados; no es el ELF directamente.

Para el montaje inicial: ambas memorias a 3,3 V y masa común, un condensador de desacoplo de 100 nF junto a cada chip, y las entradas HOLD/WP o sus equivalentes en el estado definido por el datasheet para SPI simple. La asignación exacta de pines y conectores de la FPGA se hará antes de conectar. No se cambia ni utiliza aquí la Flash de configuración de la propia placa.

Las 31 capturas de RAM, la fase incorrecta del comando y los tiempos de CS/SCK permanecen en el hardware original. Una memoria compatible no garantiza por sí sola que el sistema completo funcione: es precisamente lo que se estudiará con estas pruebas.

Fuentes primarias:

- [Microchip 23LC1024: página del fabricante](https://www.microchip.com/en-us/product/23LC1024).
- [Datasheet Microchip 23A1024/23LC1024](https://ww1.microchip.com/downloads/en/DeviceDoc/20005142C.pdf), secciones 2.2 a 2.7, tabla 2-1 y selección de dispositivo.
- [Datasheet Winbond W25Q32JV, publicado por el distribuidor Mouser](https://www.mouser.com/datasheet/2/949/w25q32jv_revg_03272018_plus-1489806.pdf), características, operación SPI y READ 03h.
