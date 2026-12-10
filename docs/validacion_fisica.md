# Validación física

![Sistema montado](imagenes/pruebas_fisicas/montaje_fisico.jpeg)

El montaje conecta la Cyclone IV, Flash W25Q128, SRAM 23K256, Pico y analizador lógico. La Pico recibe TX del CPU y devuelve expresiones por RX. Las capturas siguientes corresponden a sesiones previas aportadas por el autor; esta reorganización no programa hardware.

## Resultados de la sesión

| Expresión | Respuesta |
|---|---:|
| 69*89 | 6141 |
| 56-13 | 43 |
| 89/5 | 17 |
| 999-1587 | -588 |
| 789*9 | 7101 |
| 87*85 | 7395 |
| 12+3 | 15 |
| 5*9 | 45 |
| 23-65 | -42 |
| 98*98 | 9604 |
| 75+98 | 173 |
| 95-98 | -3 |

![Consola Pico](imagenes/pruebas_fisicas/uart/04_consola_calculadora.png)

No se conserva para esa sesión un hash de SOF y firmware que permita atribuirla a las cuatro versiones. Se registra como validación física de la integración UART/calculadora. La tabla comparativa de cada arquitectura usa simulaciones e informes Quartus identificados por sus fuentes.

## Captura UART

![Operación y eco](imagenes/pruebas_fisicas/uart/01_operacion_y_eco.png)
![Fin de operación](imagenes/pruebas_fisicas/uart/02_fin_operacion.png)
![Resultado y prompt](imagenes/pruebas_fisicas/uart/03_resultado_y_prompt.png)

Las capturas muestran caracteres enviados, eco, terminador, resultado `9604` y prompt. No permiten medir por sí solas el número de IRQ internas. El aviso rojo del segundo decodificador sin canales es una configuración del visor, no un error de trama del primer decodificador.

Para grabar los ocho canales durante cinco segundos a 24 MHz, sin trigger:

```bash
sigrok-cli -d fx2lafw -c samplerate=24m --time 5s -o uart_5s.sr
pulseview -i uart_5s.sr
```

En el decodificador UART selecciona RX/TX según los cables reales, 115200 baudios, 8 bits, paridad None, un stop, LSB primero, sin inversión y formato ASCII. A 24 millones de muestras/s hay aproximadamente 208 muestras por bit UART. Esa tasa no permite reconstruir de forma fiable el reloj de CPU de 22,5 MHz; usa la salida de reloj dividida.

## Pruebas de memoria previas

El registro físico aportado identifica JEDEC `EF4018` y borrado/programación/verificación con dos patrones en los sectores `000000`, `123000` y `FFF000`, terminando en `FLASH RW PASS`. El diagnóstico SRAM informó `MODE 40 OK`, límites correctos y dos pasadas de 32768 bytes, terminando en `23K256 PASS`. Son pruebas de los dispositivos y su enlace SPI, no medidas de rendimiento de todos los bancos de registros.

[Cómo repetir el montaje y la carga](implementacion_fpga.md) · [Cableado](conexiones.md).
