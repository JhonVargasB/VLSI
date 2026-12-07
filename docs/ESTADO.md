# Estado de implementación

Revisión: 7 de diciembre de 2026.

Los commits de origen y los hashes se registran en `docs/ORIGENES.json`, `docs/INTEGRACION_ORIGEN.json` y en los manifiestos de cada variante. Las ramas conservan las diferencias de RTL, integración y firmware entre versiones.

## Interrupciones

El CPU IRQ implementa `interrupt_request`, retención sticky, CSR simplificados y retorno de interrupción. En `main`, la IRQ de fin de transmisión UART y la entrada externa sincronizada se combinan por OR y están conectadas al CPU. Se verificaron la ISR, la pila y el retorno en simulación. `desarrollo/cpu-irq` conserva la integración previa sin fuentes conectadas. Ver [INTEGRACION.md](INTEGRACION.md).

## SPI del chip original

La referencia Femto UN f15fccd conserva sus archivos originales. Se reprodujeron en simulación comandos SPI incorrectos y datos desplazados de Flash, además de la recepción de 31 bits de RAM. El script Python compensa el desplazamiento de datos cuando llega correctamente READ; no corrige el comando ni certifica el arranque completo. Estos resultados corresponden a RTL, no a mediciones del chip físico.

## FPGA y Raspberry Pi Pico

Placa RZ301 con EP4CE10E22C8 y reloj de entrada de 50 MHz. Se verificaron en simulación memorias internas, integración del CPU, displays y variantes de reloj. La programación JTAG de la placa se comprobó; el enlace físico UART-Pico sigue pendiente. La Pico superó la prueba local de loopback UART.

El proyecto `cpt_test_clkdiv` utiliza CPU y memorias internas con observación en displays, sin UART física. El top `fpga_top` incluye UART y utiliza otro flujo de compilación.

Los documentos `README_ORIGEN.md` se conservan como referencia histórica del proyecto de origen. Los resultados de esta implementación figuran en `docs/VALIDACION.md`.
