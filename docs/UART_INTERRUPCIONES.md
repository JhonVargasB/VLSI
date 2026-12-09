# UART e interrupciones

El periférico original tiene dos registros: DATA en 0x00400008 y CTRL/STATUS en 0x00400010. El programa original consulta STATUS para saber si TX está ocupado o si llegó un dato. No tiene una salida IRQ.

En la versión actual se conserva ese mapa y se añade una salida irq:

- RX: se genera un pulso cuando rx_avail pasa a 1. El dato queda disponible hasta que la ISR confirma su lectura con RX_ACK.
- TX: se genera un pulso cuando tx_busy pasa de 1 a 0, al terminar el carácter. No se conecta directamente busy como interrupción.
- La IRQ UART se combina mediante OR con el pulso de interrupción externa y entra a interrupt_request del CPU.

El firmware configura mtvec y habilita MIE mediante mstatus. Al aceptar la interrupción, el CPU guarda la dirección de continuación en mepc. La ISR conserva los temporales que utiliza, atiende RX/TX, actualiza las banderas del buzón y vuelve con mret. El programa principal espera esas banderas de software.

[RTL del periférico actual](../femtoRV/fpga_23k256/rtl/peripheral_uart_rx_tx_irq.v) · [Rutina ISR en ensamblador](../femtoRV/fpga_23k256/firmware/calculator_uart_irq.S).
