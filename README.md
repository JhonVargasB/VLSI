# VLSI · avances de FemtoRV

Trabajo de estudio y desarrollo de Jhon Yunior Vargas Basurco sobre FemtoRV: CPU RISC-V, ensamblador, periféricos, simulación y pruebas FPGA.

## Diagrama de bloques creado por Jhon

![Diagrama de bloques del sistema FemtoRV creado por Jhon](docs/imagenes/sistema_completo_jhon.drawio.png)

Diagrama de estudio del sistema con CPU, decodificador, controladores SPI, memorias y UART. Se conserva la imagen original del autor; no representa todavía una UART con IRQ conectada ni certifica el funcionamiento de todas las variantes. Los diagramas específicos de cada rama complementan esta vista.

## Elegir una versión

El código está organizado en ramas. `main` es esta portada y el índice de resultados; no mezcla fuentes de distintas variantes.

| Rama | Contenido | Estado |
|---|---|---|
| [referencia/chip-original](https://github.com/JhonVargasB/VLSI/tree/referencia/chip-original) | Femto UN f15fccd intacto, pruebas SPI, compensación Python y GTKWave. | Defectos reproducidos. El parche de datos no resuelve todos los fallos del sistema. |
| [desarrollo/cpu-irq](https://github.com/JhonVargasB/VLSI/tree/desarrollo/cpu-irq) | CPU IRQ local elegido, diagramas de bloques, ensamblador y simulación. | CPU con CSR/IRQ simplificados; entrada de IRQ aún sin conectar a UART. |
| [fpga/cyclone-iv](https://github.com/JhonVargasB/VLSI/tree/fpga/cyclone-iv) | ROM/RAM internas, Cyclone IV, displays, divisor de reloj, UART y receptor Pico. | Flujos de simulación reproducibles; el enlace físico UART-Pico sigue pendiente de diagnóstico. |
| [historial/cpu-nueva](https://github.com/JhonVargasB/VLSI/tree/historial/cpu-nueva) | Primera integración del CPU nuevo y apuntes de ensamblador. | Se conserva como etapa previa, con sus modificaciones locales. |

```bash
git clone https://github.com/JhonVargasB/VLSI.git
cd VLSI
git switch fpga/cyclone-iv
```

Cada rama tiene sus fuentes en `femtoRV/` y un `LEEME_VARIANTE.md` con comandos. Las simulaciones y compilaciones se generan localmente; no se cargan automáticamente programas en la FPGA o la Pico.

## Alcance real

- El CPU original fabricado y el CPU IRQ son versiones diferentes.
- La UART por interrupciones es una propuesta pendiente, no una funcionalidad ya integrada.
- Hay validaciones de simulación y trabajos de placa: no se presentan como equivalentes.
- El ejemplo `cpt_test_clkdiv` de estudio no contiene una UART física.
- Las fuentes de origen, autores y licencias se identifican en `TERCEROS.md`.

Consulta [docs/ESTADO.md](docs/ESTADO.md) y [docs/VALIDACION.md](docs/VALIDACION.md). Las capturas, diagramas y notas pertenecen a la variante que los acompaña.
