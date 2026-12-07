# Estado y versiones

Preparación de publicación: 7 de diciembre de 2026.

Las variantes se exportaron desde tres carpetas de trabajo independientes, conservando sus cambios locales. Los hashes del CPU y los commits de origen figuran en `ORIGEN_VARIANTE.json` de cada rama. No se conserva aquí todo el historial ni los archivos ajenos del repositorio VLSI original: los commits históricos se referencian para trazabilidad.

## Interrupciones

El CPU IRQ contiene `interrupt_request`, retención sticky, mstatus/mtvec/mepc/mcause y retorno simplificado. La integración actual no conecta IRQ a una fuente. Se propone un pulso de fin de transmisión UART y una ISR. Todavía no se ha implementado esa conexión.

## SPI original

La referencia Femto UN f15fccd conserva sus archivos. En simulación se reprodujeron comandos mal recibidos y datos desplazados de Flash, y recepción de 31 bits de RAM. El script Python compensa el desplazamiento de datos en las fases con READ correcto; no basta para certificar arranque o funcionamiento completo. No se afirma que un ensayo RTL sea una medición del chip físico.

## FPGA y Pico

Placa RZ301 / EP4CE10E22C8, entrada de 50 MHz. Los diseños de memoria interna y reloj lento tienen bancos de simulación. La placa pudo programarse en las sesiones previas; el enlace UART-Pico no llegó a validarse físicamente. La Pico superó su loopback local. Se dispone de analizador lógico para continuar el diagnóstico.

La documentación histórica `README_ORIGEN.md` puede contener afirmaciones del proyecto de origen que no representan las validaciones propias de esta publicación. El estado propio es el de este documento y los registros de validación.
