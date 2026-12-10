# Verificación de la reorganización

La rama parte de `main@1505532a93d9d52ccb69158c9edd1baa766dfdbf`. Se conserva main y las ramas históricas. El [inventario inicial](inventario_inicial.json) precede al movimiento de archivos.

## Cambios separados

1. Consolidación de los avances locales ya existentes: arranque normal con configuración SRAM, diagnóstico ASM separado, saludo y cliente Pico con comprobación de eco. Estas diferencias estaban fuera del main publicado.
2. Movimiento de las cuatro versiones y actualización de rutas de construcción; conservación del antecedente experimental.
3. Interfaz Make, benchmarks de operandos/UART, IRQ externa en las cuatro simulaciones y validación de ondas. Se corrigió la medición de profundidad de pila: se empieza a contar cuando SP alcanza su valor inicial, evitando el transitorio de LUI/ADDI.
4. Documentación, imágenes originales, informes actuales, gráficas y comprobación desde copia limpia.

No se cambió la arquitectura del CPU para reorganizarla. Los cambios funcionales preexistentes quedan en el primer commit; las nuevas comprobaciones y contadores pertenecen al testbench.

## Reproducción comprobada

Los resultados de simulación, timing y utilización se encuentran en [resultados](../resultados.md) y sus archivos JSON. Los cuatro diseños de ejecución y sus cuatro programadores se compilaron en Quartus 25.1std. No se programó la placa.

La exportación limpia del árbol `a654581050747d2ab97ce6d731b674b393ae05ff` (commit publicado `7ce3fbf2ae87137a0ec2654491966488ea5ef7c7`; commit local de prueba `20488b94a420840d0bb21bc062cf7c3d3588c202`) completó `make test-all`: **27 grupos, todos PASS**, sin Quartus ni hardware. [Índice JSON](copia_limpia_tests.json) y [salida del comando](copia_limpia.txt).

Se verificó que el RTL y firmware finales son idénticos a esa copia: [equivalencia](equivalencia_copia_limpia.json). Los ciclos de las cuatro aplicaciones coinciden exactamente. Posteriormente se añadieron vistas aisladas y se alineó la fase UART en el microbenchmark; ese benchmark se volvió a ejecutar para las cuatro versiones.

Las 26 combinaciones de vista/captura activas pasaron la comprobación de nombres: [ondas](ondas.txt). Yosys revisó la jerarquía genérica y reportó cero problemas: [lint](yosys.txt). Los ocho SOF y sus informes se generaron localmente; [compilaciones](compilacion.txt). Los enlaces locales e imágenes se verifican con `make check-docs`.

Una segunda exportación limpia del árbol documentado volvió a ejecutar `make help setup benchmark sim VARIANTE=v4` y `make check-docs firmware VARIANTE=v4`: PASS. El benchmark final de las cuatro versiones coincide exactamente con los datos publicados; la simulación V4 generó y verificó las cuatro vistas. [Registro de la exportación final](exportacion_final.txt).

Los 16 diagramas, fotos y capturas originales conservan sus hashes de blob; sólo cambiaron de carpeta. Las cinco gráficas nuevas se obtienen de las métricas actuales.

Las capturas grandes y SOF quedan generados localmente.

## Incidencias corregidas durante la verificación

- La primera ejecución de las nuevas ondas Base/V3 detectó una variable de instrumentación SP sin declarar. Se añadió al testbench y se repitió la simulación completa hasta PASS; el RTL no cambió.
- El lector de informes Fitter encontró el símbolo de grados en codificación Latin-1. Se especificó esa codificación para extraer las métricas.
- La validación de la nueva vista aislada detectó dos nombres de señales que no existen en Base. Se sustituyeron por las señales reales de instrucción y operandos; se verificaron las cuatro vistas.

## Alcance

La simulación de primitivas `altsyncram` se ejecutó adicionalmente para V3/V4/V5 usando la biblioteca del fabricante. Icarus informa coerciones de puertos del modelo del fabricante y descarta atributos de síntesis; no se silencian los mensajes. Quartus redondea la profundidad de la ROM del programador; el test verifica todos los bloques válidos de firmware.

Las capturas físicas previas no identifican hashes de SOF/firmware de las cuatro variantes. Por ello se conservan como evidencia de integración, sin atribuirles la tabla de rendimiento ni la validación física de todas las arquitecturas. Queda por repetir la prueba en placa con cada pareja de programador/ejecución y registrar sus hashes.
