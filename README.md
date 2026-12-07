# VLSI · FemtoRV

Sistema RISC-V basado en FemtoRV: RTL del procesador, periféricos, firmware ensamblador, simulación y pruebas en FPGA Cyclone IV.

## Diagrama de referencia

![Diagrama de bloques del sistema FemtoRV](docs/imagenes/sistema_completo.drawio.png)

Vista de referencia con controladores SPI separados. La integración principal usa ahora SPI compartido e IRQ de UART y externa; sus conexiones se describen en [INTEGRACION.md](docs/INTEGRACION.md).

## Ramas

| Rama | Contenido | Estado |
|---|---|---|
| `main` | CPU IRQ, periférico UART con IRQ de fin de transmisión, OR con entrada externa y SPI unificado. | Simulación de integración y jerarquía RTL verificadas; límites detallados en la documentación. |
| [referencia/chip-original](https://github.com/JhonVargasB/VLSI/tree/referencia/chip-original) | RTL Femto UN f15fccd y pruebas externas del protocolo SPI. | Defectos reproducidos; la compensación de datos no resuelve todos los fallos. |
| [desarrollo/cpu-irq](https://github.com/JhonVargasB/VLSI/tree/desarrollo/cpu-irq) | CPU con CSR e interrupciones, firmware y simulación. | Entrada IRQ sin conectar a una fuente. |
| [fpga/cyclone-iv](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv) | Memorias internas, reloj, displays, UART y receptor Raspberry Pi Pico. | Simulaciones verificadas; enlace físico UART-Pico pendiente. |
| [historial/cpu-nueva](https://github.com/JhonVargasB/VLSI/tree/historial/cpu-nueva) | Primera integración del CPU y documentación de ensamblador. | Referencia histórica. |

La rama `main` contiene las fuentes integradas en `femtoRV/`. Las otras ramas conservan sus variantes de referencia y FPGA.

## Uso

```bash
git clone https://github.com/JhonVargasB/VLSI.git
cd VLSI
make test
make sim  # abre GTKWave
```

Consultar [INTEGRACION.md](docs/INTEGRACION.md) para los requisitos, las conexiones y las limitaciones de esta integración; cada variante conserva su `LEEME_VARIANTE.md`. Los archivos de simulación y compilación se generan localmente.

## Pruebas FPGA y Raspberry Pi Pico

- [Top FPGA, memorias, displays y restricciones Quartus](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv/femtoRV/fpga).
- [CPU con reloj dividido y observación en siete segmentos](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv/femtoRV/cpt_test_clkdiv).
- [Programas MicroPython y guía de conexión de la Pico](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv/pico/Prueba01).

Los bancos de simulación FPGA están incluidos. El loopback local de la Pico fue comprobado; la recepción del enlace físico FPGA-Pico continúa pendiente de validación.

## Documentación

- [Estado de implementación](docs/ESTADO.md).
- [Resultados y alcance de validación](docs/VALIDACION.md).
- [Origen de componentes y licencias](TERCEROS.md).

Las variantes del CPU, el RTL del chip original y el diseño FPGA con memorias internas se mantienen separados. El proyecto `cpt_test_clkdiv` no incluye transmisor UART físico. La validación en simulación y la medición en placa se documentan por separado.
