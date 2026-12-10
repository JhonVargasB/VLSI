# Arquitectura del SoC

![Diagrama original de integración](imagenes/arquitectura/sistema_final.png)

El diagrama representa la integración genérica con Flash y SRAM externas, UART e interrupción externa. Los proyectos FPGA conservan ese recorrido y adaptan las memorias según Base/V3/V4/V5. El programador Flash se ejecuta como un diseño FPGA separado.

| Bloque | Señales y función |
|---|---|
| `FemtoRV32` | `mem_addr`, `mem_wdata`, `mem_wmask`, `mem_rstrb`; recibe `mem_rdata`, `mem_rbusy`, `mem_wbusy` |
| Decodificación | `cs_flash`, `cs_ram`, `cs_uart`; V4/V5 añaden selección de variables internas y SRAM externa |
| Multiplexor | Devuelve el dato del recurso seleccionado al CPU |
| `UnifiedSPI23K256` | `mem_busy`, SCK/MOSI/MISO y CS independientes; arbitra cada transacción completa |
| `peripheral_uart_rx_tx_irq` | Datos, control y estado mapeados; TX, RX e `irq` |
| IRQ externa | Dos registros de sincronización y detector ascendente; OR con `uart_irq` |

La petición de memoria presenta dirección y lectura o máscara de escritura. El CPU espera mientras el controlador declara ocupado el bus. En las memorias internas V4/V5 la lectura síncrona encaja entre EXECUTE y WAIT_ALU_OR_MEM, sin espera SPI.

## Mapa FPGA

| Recurso | Base / V3 | V4 | V5 |
|---|---|---|---|
| Flash, instrucciones | `0x0000xxxx` | Igual | Igual |
| Pila | `0x10000…0x17FFF`, SRAM externa | `0x10000…0x1007F`, interna | `0x10000…0x1003F`, interna |
| SP inicial | `0x18000` | `0x10080` | `0x10040` |
| Variables | SRAM externa | `0x410000…0x41007F` | `0x410000…0x41003F` |
| SRAM externa adicional | — | `0x20000…0x27FFF` | Igual |
| UART | `0x400000` | Igual | Igual |

Las ventanas se seleccionan con los 16 bits altos; los índices reducidos producen alias fuera del tamaño físico. No hay protección de memoria. [Límites y latencias](arquitecturas_memoria.md).

## Interrupciones

La UART genera pulsos RX/TX. La entrada externa se sincroniza y convierte en pulso; `cpu_irq` combina ambos con OR. El CPU conserva una petición pendiente y la acepta al ejecutar una instrucción con MIE habilitado. Guarda el PC en `mepc`, salta a `mtvec` y bloquea anidamiento mediante su estado de atención. El firmware identifica la causa leyendo estado UART, atiende el dato y retorna mediante `MRET`.

La implementación de CSR e IRQ del CPU precede a la mejora de la UART. No hay un controlador de prioridades ni una FIFO de eventos; pulsos simultáneos pueden combinarse y el software consulta las fuentes.

## Fuentes

La integración FPGA está en `rtl/FemtoFlashSoc.v` dentro de cada versión. La integración genérica permanece en [femto.v](../femtoRV/OpenLane/src/femto.v). [Índice principal](../README.md).
