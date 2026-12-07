# VLSI · FemtoRV

Sistema RISC-V basado en FemtoRV: RTL del procesador, periféricos, firmware ensamblador, simulación y pruebas en FPGA Cyclone IV.

## Diagrama de bloques

![Diagrama de bloques del sistema FemtoRV](docs/imagenes/sistema_completo.drawio.png)

Vista del sistema con CPU, decodificador de direcciones, controladores SPI, memorias y UART. La conexión de interrupciones UART está pendiente de implementación.

## Ramas

| Rama | Contenido | Estado |
|---|---|---|
| [referencia/chip-original](https://github.com/JhonVargasB/VLSI/tree/referencia/chip-original) | RTL Femto UN f15fccd y pruebas externas del protocolo SPI. | Defectos reproducidos; la compensación de datos no resuelve todos los fallos. |
| [desarrollo/cpu-irq](https://github.com/JhonVargasB/VLSI/tree/desarrollo/cpu-irq) | CPU con CSR e interrupciones, firmware y simulación. | Entrada IRQ sin conectar a una fuente. |
| [fpga/cyclone-iv](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv) | Memorias internas, reloj, displays, UART y receptor Raspberry Pi Pico. | Simulaciones verificadas; enlace físico UART-Pico pendiente. |
| [historial/cpu-nueva](https://github.com/JhonVargasB/VLSI/tree/historial/cpu-nueva) | Primera integración del CPU y documentación de ensamblador. | Referencia histórica. |

La rama `main` contiene el índice del proyecto. Las fuentes de cada variante se encuentran en `femtoRV/` dentro de la rama correspondiente.

## Uso

```bash
git clone https://github.com/JhonVargasB/VLSI.git
cd VLSI
git switch fpga/cyclone-iv
```

Consultar `LEEME_VARIANTE.md` para los requisitos y comandos de cada diseño. Los archivos de simulación y compilación se generan localmente.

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
