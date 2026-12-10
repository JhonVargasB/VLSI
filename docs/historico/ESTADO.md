> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

> Esta página describe la integración anterior. Para las versiones actuales ver [README](../../README.md) y [resultados de memorias](RESULTADOS_MEMORIAS.md).

# Estado de implementación

Revisión: 7 de diciembre de 2026.

Los commits de origen y los hashes se registran en `docs/historico/ORIGENES.json`, `docs/historico/INTEGRACION_ORIGEN.json` y en los manifiestos de cada variante. Las ramas conservan las diferencias de RTL, integración y firmware entre versiones.

## Interrupciones

El CPU IRQ implementa `interrupt_request`, retención sticky, CSR simplificados y retorno de interrupción. En la variante principal de FPGA, RX y fin de TX generan pulsos IRQ combinados con la entrada externa sincronizada. La integración genérica anterior conserva sólo IRQ TX y externa. Se verificaron la ISR, la pila y el retorno en simulación. `desarrollo/cpu-irq` conserva la integración previa sin fuentes conectadas. Ver [INTEGRACION.md](INTEGRACION.md).

## SPI del chip original

La referencia Femto UN f15fccd conserva sus archivos originales. Se reprodujeron en simulación comandos SPI incorrectos y datos desplazados de Flash, además de la recepción de 31 bits de RAM. El script Python compensa el desplazamiento de datos cuando llega correctamente READ; no corrige el comando ni certifica el arranque completo. Estos resultados corresponden a RTL, no a mediciones del chip físico.

## FPGA y Raspberry Pi Pico

Placa RZ301 con EP4CE10E22C8 y reloj de entrada de 50 MHz. Se verificaron en simulación memorias internas, integración del CPU, displays y variantes de reloj. La programación JTAG y el enlace físico bidireccional UART-Pico se comprobaron con la calculadora de main. La Pico superó la prueba local de loopback UART.

El proyecto `cpt_test_clkdiv` utiliza CPU y memorias internas con observación en displays, sin UART física. El top `fpga_top` incluye UART y utiliza otro flujo de compilación.

Los documentos `README_ORIGEN.md` se conservan como referencia histórica del proyecto de origen. Los resultados de esta implementación figuran en `docs/VALIDACION.md`.

## Versión principal de calculadora

`femtoRV/fpga_uart_calculator/` contiene una variante autónoma con dependencias incluidas. La prueba física confirmó suma, multiplicación y división entera repetidas; la simulación incluye resta y errores. Véanse [conexiones](CONEXIONES_FPGA.md) y [consola](PRUEBA_FISICA_CALCULADORA.md). El CPU ejecuta desde Flash externa y usa RAM interna; no necesita RAM SPI ni un programador SPI en la Pico.
