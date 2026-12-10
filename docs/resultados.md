# Resultados regenerados

Fuentes: simulación funcional Icarus Verilog y Fitter/TimeQuest de Quartus Prime Lite 25.1std. CPU a **22,5 MHz**. No se programó hardware durante esta revisión.

| Versión | Operand. ciclos / CPI | 12 oper. ciclos | Tiempo (ms) | LE | Registros | M9K | Slack mín. (ns) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BASE | 384 / 3 | 5134692 | 228.209 | 3617 | 1735 | 0 | 0.185 |
| V3 | 640 / 5 | 5167590 | 229.671 | 2124 | 906 | 1 | 0.186 |
| V4 | 512 / 4 | 4428137 | 196.806 | 2177 | 906 | 4 | 0.186 |
| V5 | 640 / 5 | 4444848 | 197.549 | 3472 | 1994 | 1 | 0.186 |

El tiempo se calcula como ciclos / 22,5 MHz, a partir de la simulación. Las 12 operaciones miden desde antes de enviar el primer carácter hasta recibir el prompt de cada respuesta; se suman esos intervalos. Se excluyen programación Flash, arranque y las dos IRQ externas finales. Los operandos, baudios, divisores y puntos de medida son iguales en las cuatro versiones.

La prueba aislada recorre 128 instrucciones aritméticas, desde EXECUTE de `bench_start` a EXECUTE de `bench_end`, con memoria ideal. El CPI sólo corresponde a ese fragmento: no representa toda la aplicación.

| Comparación | Diferencia de operandos | Reducción de ciclos de operandos | Diferencia de aplicación | Reducción de aplicación |
|---|---:|---:|---:|---:|
| V3 → V4 | 128 | 20.00% | 739453 | 14.31% |
| V3 → V5 | 0 | 0.00% | 722742 | 13.99% |
| BASE → V3 | -256 | -66.67% | -32898 | -0.64% |
| BASE → V4 | -128 | -33.33% | 706555 | 13.76% |
| BASE → V5 | -256 | -66.67% | 689844 | 13.43% |

Una diferencia positiva indica menos ciclos en la versión de destino; negativa indica más. V4 reduce un 20% el fragmento aislado respecto a V3. La mejora de aplicación también depende de que pila y variables dejan de pasar por SPI; no se atribuye toda al banco de registros.

## Recursos y timing

Base implementa el banco en lógica. V3/V5 usan un M9K para el banco. V4 usa dos M9K físicos para su banco de dos puertos de 32 bits y uno para cada memoria interna. V5 conserva pila y variables en registros con CE. El Fitter identifica esas instancias en `evidencia/actual/memorias_fitter.txt` de cada versión. La pila máxima medida en las cuatro simulaciones es 32 B.

El slack mínimo es el menor de las comprobaciones de TimeQuest y no es una estimación de Fmax ni necesariamente el camino crítico del CPU. Los scripts comprueban slack no negativo y ausencia de relojes/puertos sin restricciones. Las áreas incluyen SoC, PLL, inicialización mínima, display y depuración; excluyen el programador Flash separado. Los registros sombra de V3–V5 están incluidos. Estos recursos FPGA no equivalen al área ASIC de OpenRAM.

## Polling frente a IRQ

El benchmark usa una trama H y la misma suma 528, con memoria ideal y reloj común. Se iguala el número de instrucciones previo al intervalo y se comprueba la misma fase UART entre los dos modos. Antes se transmite el saludo fuera del intervalo medido. Los ciclos de espera incluyen el recorrido de instrucciones de espera fuera de la ISR. Ambas variantes pueden seguir esperando después del trabajo útil: no se presenta IRQ como CPU totalmente libre de esperas.

| CPU | Modo | Ciclos | Espera | Útiles durante TX | Latencia IRQ | Entrada ISR | Salida ISR | Trama (ciclos) |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| BASE | polling | 2376 | 2071 | 0/96 | — | — | — | 1953 |
| BASE | irq | 2105 | 1779 | 96/96 | 3 | 10 | 7 | 1953 |
| V3 | polling | 2476 | 1969 | 0/96 | — | — | — | 1953 |
| V3 | irq | 2020 | 1480 | 96/96 | 4 | 16 | 11 | 1953 |
| V4 | polling | 2461 | 2055 | 0/96 | — | — | — | 1953 |
| V4 | irq | 2093 | 1660 | 96/96 | 4 | 13 | 9 | 1953 |
| V5 | polling | 2476 | 1969 | 0/96 | — | — | — | 1953 |
| V5 | irq | 2020 | 1480 | 96/96 | 4 | 16 | 11 | 1953 |

La duración real de la trama se mantiene; el intervalo `tx_busy` puede incluir espera previa al start y depende de la fase del generador de baudios. Las 96 instrucciones útiles se ejecutan durante TX con IRQ y después de TX con polling. Latencia, entrada y salida se definen por los puntos del [benchmark UART](uart_interrupciones.md), no por observación de la consola.

## Gráficas

![Operandos](imagenes/simulaciones/resultados/operand_cycles.svg)

![Aplicación](imagenes/simulaciones/resultados/application_cycles.svg)

![Elementos lógicos](imagenes/simulaciones/resultados/logic_elements.svg)

![Registros](imagenes/simulaciones/resultados/registers.svg)

![M9K](imagenes/simulaciones/resultados/m9k.svg)

## Trazabilidad

[Datos JSON y hashes RTL](datos/resultados.json) · [UART JSON](datos/uart.json). Los informes reducidos regenerados están en `femtoRV/fpga_*/evidencia/actual/`. Los archivos brutos locales se indican en el JSON. `make results` exige que existan las simulaciones y compilaciones; no rellena métricas ausentes con valores históricos.

Los valores previos 2885/3027/4242 LE incluían el test autónomo de SRAM en el diseño de ejecución. La implementación consolidada usa sólo configuración de modo; por eso esa tabla histórica no se mezcla con el Fitter actual. Los [informes anteriores](historico/RESULTADOS_MEMORIAS.md) se conservan identificados como antecedentes.

Reproducir: `make test-all`, `make sim VARIANTE=base` (repetir para v3/v4/v5), `python3 scripts/compile_all.py` con QUARTUS_ROOT configurado, `make benchmark` y `make results`.
