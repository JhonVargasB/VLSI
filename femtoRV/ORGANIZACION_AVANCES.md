# Organización de los avances de FemtoRV

Inventario revisado el 7 de diciembre de 2026. Este documento prepara la organización de un repositorio propio; no crea un remoto, no cambia de rama y no publica archivos.

## Qué conservamos hoy

El repositorio Git actual comienza en `VLSI/`, no en `femtoRV/`. Su remoto `origin` apunta a `https://github.com/cicamargoba/VLSI.git`. No es el destino elegido para publicar los avances personales. La publicación se preparará en un repositorio propio, manteniendo autores, licencias y enlaces al origen.

| Trabajo | Ubicación actual | Rama / estado |
|---|---|---|
| Carpeta actual y CPU IRQ que estamos revisando | `VLSI/femtoRV/` | `main` en `d9c065f`, con modificaciones locales y archivos nuevos sin commit. |
| Primera integración del CPU nuevo y material de ensamblador | `VLSI-prueba-cpu/femtoRV/` | `prueba/cpu-nueva` en `3780d8a`, con cambios locales en ensamblador y GTKWave. |
| Memorias internas, placa Cyclone IV, displays y reloj lento | `VLSI-fpga-memoria/femtoRV/` | `prueba/fpga-memoria` en `c0af9d4`, con cambios locales en notas y una carpeta de RTL. |
| Original fijo de Femto UN y experimentos externos | `VLSI/femtoRV/chip_original_femto_UN/` | Carpeta nueva todavía sin commit. Referencia `cicamargoba/femto_UN@f15fccd61c0d7f772b568227f1c214a571f5258e`, verificada por manifiesto. |
| Receptor y prueba local de UART en Pico | `/home/jhon/Proyectos/RaspberryPico/Prueba01/` | Proyecto independiente; copiar sus fuentes y notas pertinentes, sin el entorno `.venv`. |

Las tres copias de `femtorv32_quark_un_irq.v` tienen contenido diferente. La variante FPGA añade observación e integración propias; no se debe sustituir una copia por otra basándose solo en el nombre del archivo.

## Organización propuesta en un repositorio propio

Las carpetas organizan componentes; las ramas separan variantes del diseño. No hace falta crear una rama permanente por cada periférico.

| Rama propuesta | Propósito |
|---|---|
| `main` | Entrada del proyecto: README, estado real de las pruebas, instrucciones y documentación de la versión consolidada. No presentarla como sistema completo validado hasta realizar las comprobaciones correspondientes. |
| `referencia/chip-original` | Instantánea fija de Femto UN, manifiesto de integridad y pruebas externas de sus defectos. No modificar el RTL congelado. |
| `desarrollo/cpu-irq` | CPU local elegido para estudiar y desarrollar interrupciones. Incluye los diagramas actuales. Mantener separada la primera variante de `prueba/cpu-nueva` mediante un punto histórico identificado. |
| `fpga/cyclone-iv` | Trabajo de placa: ROM/RAM internas, tops, divisor, displays, pines y pruebas UART/Pico. Mantener comandos reproducibles y registrar qué se probó en simulación o en placa. |

La futura conexión de interrupciones UART puede trabajarse como una rama temporal `feature/uart-irq`, nacida de la versión elegida. Antes de integrarla, comprobar el pulso, recepción por el CPU, ISR y retorno. No unir automáticamente las ramas con distintas versiones del CPU.

## Estado que debe figurar en el README

- CPU IRQ: existe entrada `interrupt_request`, retención sticky y CSR simplificados. En la integración actual no está conectada a una fuente. Todavía no se ha añadido la salida IRQ de la UART.
- Diagrama actual: `diagrams/estudio/cpu_irq_actual/`; describe los archivos locales seleccionados y conserva sus hashes de referencia.
- SPI del original: defectos reproducidos en RTL. El script de desplazamiento compensa datos cuando llega correctamente READ; no arregla el comando incorrecto ni el conteo de RAM. El sistema completo no está certificado como arrancando correctamente.
- FPGA: separar la prueba con UART del proyecto `cpt_test_clkdiv`, que no contiene UART. El enlace físico FPGA-Pico no quedó resuelto en la sesión anterior; no documentarlo como aprobado.
- Simulación frente a medición: indicar siempre cuál se realizó. Una captura de GTKWave no equivale a una captura física del analizador lógico.
- Conexión UART propuesta: salida de un bit en `peripheral_uart`, detector de fin de TX a partir de `tx_busy` y conexión a `CPU.interrupt_request`. Requiere además inicialización de CSR e ISR. Propuesta todavía no implementada.

## Qué publicar

Fuentes `.v` y `.S`, scripts `.py`, Makefiles, linker scripts, restricciones Quartus, configuraciones `.gtkw`, documentación propia, diagramas y fuentes pertinentes de la Pico. Conservar el origen y las licencias de código reutilizado. Identificar las versiones del compilador y simulador necesarias.

Excluir por defecto los directorios `build/`, bases de datos y resultados de compilación Quartus, `a.out`, `.o`, `.elf`, trazas `.vcd` grandes, entornos `.venv`, instaladores y descargas. Las imágenes de firmware inicial pueden regenerarse desde las fuentes; cualquier excepción necesaria debe quedar explicada. Los `.sof` que se desee distribuir pueden publicarse como artefactos identificados de una versión, en vez de mezclarlos con el código fuente.

No copiar automáticamente libros, documentación de terceros o herramientas completas por estar dentro del repositorio padre. Revisar licencias y el contenido real antes de publicar. Las capturas `.sr` útiles pueden acompañar un experimento concreto, indicando su reloj, programa y conexiones.

## Secuencia para preparar la publicación

1. Confirmar nombre del repositorio propio y visibilidad pública o privada.
2. Crear una copia de preparación separada, conservando el árbol relativo necesario para que los Makefiles sigan funcionando. No reorganizar rutas de RTL y firmware sin actualizar y probar el flujo.
3. Guardar cambios locales de las tres carpetas como puntos identificados, sin sobrescribir variantes ni incluir resultados generados accidentalmente.
4. Incorporar fuentes y documentación de cada variante, manteniendo intacta la referencia del chip. Comprobar su manifiesto antes y después.
5. Preparar README, exclusiones de Git y los puntos históricos de las pruebas relevantes. Registrar validaciones y limitaciones.
6. Verificar los comandos de cada rama y revisar el conjunto concreto que se publicará.
7. Publicar en el repositorio propio; conservar el remoto del profesor como referencia de origen, no como destino de estos cambios.

No se han realizado aún commits de preparación, creación de ramas nuevas ni publicación remota como parte de este inventario.
