> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# Prueba física: calculadora y UART

9 de diciembre de 2026. Capturas de PulseView y de la consola MicroPython de la Pico durante la prueba de la calculadora en FPGA. La UART se decodifica a 115200 baudios, 8N1 y en ASCII.

## Operación y eco

![Envío de 98*98 y eco recibido](../imagenes/pruebas_fisicas/uart/01_operacion_y_eco.png)

Se envían los caracteres de `98*98`. La FPGA devuelve el eco de cada carácter.

![Fin de operación e inicio de respuesta](../imagenes/pruebas_fisicas/uart/02_fin_operacion.png)

Después del último dígito y del salto de línea comienza la respuesta con `= `.

## Resultado y nueva operación

![Resultado 9604 y prompt](../imagenes/pruebas_fisicas/uart/03_resultado_y_prompt.png)

La FPGA devuelve `9604`, seguido de salto de línea y `> `. Coincide con `98 × 98` y deja disponible la siguiente operación.

El aviso rojo pertenece a un segundo decodificador sin canales asignados. El primer decodificador muestra la comunicación.

## Consola de la Pico

![Operaciones consecutivas en la calculadora](../imagenes/pruebas_fisicas/uart/04_consola_calculadora.png)

| Operación | Resultado observado |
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

Los doce resultados son correctos. La división devuelve el cociente entero. La consola continúa en `Operacion:` después de varias operaciones consecutivas.

Las capturas verifican el intercambio UART físico y los resultados de esta sesión. Las IRQ RX/TX se comprueban en las simulaciones y en el RTL; estas imágenes de pines no muestran las señales internas de interrupción. Tampoco identifican por sí solas todas las variantes de memoria.

[UART e interrupciones](UART_INTERRUPCIONES.md) · [Conexiones](CONEXIONES_SPI.md) · [Prueba física anterior](PRUEBA_FISICA_CALCULADORA.md).
