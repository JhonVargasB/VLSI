> Antecedente conservado. La documentación vigente está en [la portada](../../README.md).

# UART e interrupciones

## Periférico original

![Periférico UART original](../imagenes/arquitectura/uart_original.png)

El diagrama original muestra el registro de datos, el registro de control, el motor UART y el multiplexor de lectura. No incluye la salida IRQ añadida en la implementación actual.

El periférico original tiene dos registros: DATA en 0x00400008 y CTRL/STATUS en 0x00400010. El programa original consulta STATUS para saber si TX está ocupado o si llegó un dato. No tiene una salida IRQ.

## UART mejorada

![UART mejorada con detectores de flanco e IRQ](../imagenes/arquitectura/uart_mejorada.png)

En la versión actual se conserva ese mapa y se añade una salida irq:

- RX: se genera un pulso cuando rx_avail pasa a 1. El dato queda disponible hasta que la ISR confirma su lectura con RX_ACK.
- TX: se genera un pulso cuando tx_busy pasa de 1 a 0, al terminar el carácter. No se conecta directamente busy como interrupción.
- La IRQ UART se combina mediante OR con el pulso de interrupción externa y entra a interrupt_request del CPU.

El firmware configura mtvec y habilita MIE mediante mstatus. Al aceptar la interrupción, el CPU guarda la dirección de continuación en mepc. La ISR conserva los temporales que utiliza, atiende RX/TX, actualiza las banderas del buzón y vuelve con mret. El programa principal espera esas banderas de software.

[RTL del periférico actual](../../femtoRV/fpga_base/rtl/peripheral_uart_rx_tx_irq.v) · [Rutina ISR en ensamblador](../../femtoRV/fpga_base/firmware/calculator_uart_irq.S).

## Detectores de flanco

Los tres detectores usan un flip-flop para guardar el valor anterior. El pulso dura un ciclo del reloj; no depende del retardo de una compuerta NOT.

| Señal | Cambio | Acción |
|---|---|---|
| `uart_ctrl[3]` | 0 → 1 | Una petición de transmisión |
| `rx_avail` | 0 → 1 | Interrupción RX |
| `tx_busy` | 1 → 0 | Interrupción TX |

En los dibujos de los detectores, EN debe permanecer habilitado y CLK conectarse al reloj del sistema. En el RTL los registros previous se actualizan cada ciclo; el reset define su valor inicial. Las señales observadas son internas y síncronas. La entrada UART RX externa pasa por el sincronizador del motor UART.

### Flanco ascendente

![Detector síncrono de flanco ascendente](../imagenes/arquitectura/detector_flanco_ascendente.png)

Detecta `actual & ~anterior`. Se utiliza para la petición de transmisión y para avisar que llegó un dato.

### Flanco descendente

![Detector síncrono de flanco descendente](../imagenes/arquitectura/detector_flanco_descendente.png)

Detecta `anterior & ~actual`. Se utiliza para avisar que terminó la transmisión.

## Conexión al CPU

![Sistema completo e interrupciones UART/externa](../imagenes/arquitectura/sistema_final.png)

`irq_rx | irq_tx` forma la petición de la UART. Se combina mediante OR con el pulso de la interrupción externa y llega a `interrupt_request`. El CPU guarda la petición pendiente y la atiende en EXECUTE si `mstatus` habilita interrupciones y no está dentro de otra ISR.

## Capturas en placa

[Operación, eco, resultado y consola](PRUEBA_UART_ANALIZADOR.md): cuatro capturas de la comunicación real entre FPGA y Pico.
