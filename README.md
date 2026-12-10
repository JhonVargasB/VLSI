# FemtoRV — Arquitecturas de memoria e interrupciones UART

**Repositorio de: Jhon Vargas.** Proyecto del curso **Temas Avanzados en Sistemas Digitales**, basado en el procesador RISC-V FemtoRV proporcionado por el profesor. Se integran memorias, un controlador SPI compartido y una UART con interrupciones; las cuatro arquitecturas se adaptan a una FPGA Cyclone IV EP4CE10.

## Arquitectura

El CPU accede a Flash, SRAM y UART mediante un bus de memoria, un decodificador y un multiplexor de lectura. La Flash contiene las instrucciones; la pila y las variables dependen de la versión. [Arquitectura y mapa](docs/arquitectura.md).

![Sistema con SPI compartido e interrupciones](docs/imagenes/arquitectura/sistema_final.png)

## UART con interrupciones

Mi aporte individual es la mejora del periférico UART: genera una interrupción al recibir un byte y otra al terminar una transmisión. La integración combina estas peticiones con la interrupción externa. Los CSR y el retorno `MRET` ya pertenecían al CPU de referencia.

![UART mejorada](docs/imagenes/arquitectura/uart_mejorada.png)

La demostración de concurrencia suma **1…32 = 528** durante la comunicación. Un benchmark separado compara polling e IRQ con el mismo trabajo y reloj. La calculadora es una aplicación de validación integrada y espera banderas de software. [Periférico, ISR y mediciones](docs/uart_interrupciones.md).

## SPI compartido

Flash y SRAM comparten SCK, MOSI y MISO, con un CS por dispositivo. El controlador mantiene detenido el acceso del CPU mediante `busy`. El RTL genérico y la adaptación a la SRAM 23K256 usan cabeceras distintas. [Protocolo y adaptación](docs/controlador_spi.md).

## Versiones

| Versión | Banco de registros 32 × 32 | Pila y variables | Código |
|---|---|---|---|
| Base | Registros convencionales | SRAM externa | [fpga_base](femtoRV/fpga_base) |
| V3 | SRAM síncrona 1RW | SRAM externa | [fpga_v3](femtoRV/fpga_v3) |
| V4 | SRAM síncrona 1RW + 1R | Dos memorias internas 32 × 32 en M9K | [fpga_v4](femtoRV/fpga_v4) |
| V5 | SRAM síncrona 1RW | Dos memorias internas 16 × 32 con CE | [fpga_v5](femtoRV/fpga_v5) |

[Puertos, estados y latencias](docs/arquitecturas_memoria.md). El diseño genérico se conserva en [OpenLane](femtoRV/OpenLane); los antecedentes de FPGA están en [experimental](experimental/README.md).

## Resultados

La prueba aislada de 128 instrucciones mide **384 / 640 / 512 / 640 ciclos** en Base/V3/V4/V5. V4 usa un ciclo menos por instrucción que V3. La aplicación completa también refleja la ubicación de pila y variables.

[Tabla regenerada, timing y gráficas](docs/resultados.md). Cada resultado identifica si procede de simulación, Quartus o una prueba física.

## Simulación reproducible

```bash
make setup
make test-all
make sim VARIANTE=v3
make wave VARIANTE=v3
make benchmark
make results
```

Sólo se necesitan Python, Make, Icarus Verilog y binutils RISC-V para las pruebas. GTKWave permite ver las ondas. [Dependencias, pruebas y puntos de medida](docs/simulacion.md).

## Implementación FPGA

```bash
export QUARTUS_ROOT=/ruta/a/quartus
make firmware VARIANTE=v3
make programador VARIANTE=v3
make fpga VARIANTE=v3
```

Estos comandos compilan; no programan la placa. Primero se carga el programador de Flash correspondiente al firmware y después el diseño de ejecución de la misma versión. [Procedimiento y archivos SOF](docs/implementacion_fpga.md), [pines y cableado](docs/conexiones.md).

## Validación física

![Montaje físico del sistema](docs/imagenes/pruebas_fisicas/montaje_fisico.jpeg)

Se conservan las capturas de UART y los resultados de la calculadora recibidos mediante Raspberry Pi Pico. Son evidencias de sesiones físicas concretas; la verificación regenerada de las cuatro versiones es por simulación y Quartus. [Evidencias y analizador lógico](docs/validacion_fisica.md).

## Referencias y créditos

El CPU deriva del trabajo de Bruno Levy y Matthias Koch y del material del profesor [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI) y [cicamargoba/femto_UN](https://github.com/cicamargoba/femto_UN). Las arquitecturas V3–V5 parten de [dmejiaho/femto_UN_versiones](https://github.com/dmejiaho/femto_UN_versiones) y [SebastianRodriguez05/femto_UN_Pruebas](https://github.com/SebastianRodriguez05/femto_UN_Pruebas).

[Commits, rutas y autoría](docs/referencias.md) · [Licencias de terceros](TERCEROS.md).
