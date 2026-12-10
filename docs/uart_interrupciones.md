# UART e interrupciones

La UART original expone datos recibidos y estado mediante `d_out`. El firmware consulta `tx_busy` antes de transmitir y `rx_avail` antes de leer. Esa espera por polling ocupa instrucciones del CPU.

![Periférico original](imagenes/arquitectura/uart_original.png)

La versión mejorada conserva esos registros y añade una salida `irq`. El aporte individual comprende el periférico y su integración con la petición externa del SoC; los CSR y la atención de interrupciones ya estaban en FemtoRV.

![Periférico mejorado](imagenes/arquitectura/uart_mejorada.png)

| Dirección | Lectura | Escritura |
|---|---|---|
| UART + `0x08` | Byte RX en bits 7:0 | Byte TX |
| UART + `0x10` | `tx_busy[9]`, `rx_avail[8]`, `rx_error[7]` | `tx_wr[3]`, LED[2], `rx_ack[0]` |

La escritura de control se devuelve a cero después de solicitar la operación. Un detector ascendente de `uart_ctrl[3]` genera un único `tx_start`, aunque el acceso a Flash mantenga la solicitud alta durante varios ciclos.

## Detectores síncronos

El registro guarda el nivel del ciclo anterior. Las ecuaciones son `rise = actual & ~anterior` y `fall = anterior & ~actual`. El pulso dura un ciclo de reloj para una transición que permanece estable hasta el siguiente muestreo. No se utiliza el retardo de propagación de un inversor como temporizador.

![Flanco ascendente](imagenes/arquitectura/detector_flanco_ascendente.png)
![Flanco descendente](imagenes/arquitectura/detector_flanco_descendente.png)

- RX: flanco ascendente de `rx_avail`; el byte permanece disponible hasta `rx_ack`.
- TX: flanco descendente de `tx_busy`; indica transmisión terminada, no ocupación.
- Externa: dos registros de sincronización antes del detector ascendente. Una entrada mantenida alta produce una petición; debe bajar antes de rearmarse.

La OR combina UART y petición externa. La ISR consulta el estado, reconoce RX y actualiza banderas. Los pulsos no forman una cola; el protocolo con eco evita que la Pico envíe otro byte antes de recibir confirmación. El diseño no admite recepción ilimitada sin control de flujo.

## Trabajo concurrente: suma 1…32

El firmware [uart_irq_work_demo.S](../femtoRV/firmware/asm/uart_irq_work_demo.S) transmite `Hola mundo` y calcula la suma **528**. El test comprueba cada suma parcial, trabajo durante `tx_busy`, continuación después de la ISR, restauración de pila, IRQ UART y petición externa mantenida/rearmada.

```bash
make -C femtoRV test_work
# Vista genérica existente:
make -C femtoRV sim_work
```

Las señales relevantes son `integration_tb.s0_x8` (iteración), `integration_tb.s1_x9` (suma), `integration_tb.s2_x18` (IRQ), `integration_tb.dut.per_uart.tx_busy`, PC, estado y petición IRQ. El comprobador de ondas valida los nombres concretos de las vistas guardadas.

La ejecución regenerada verifica 32 sumas parciales: una durante la transmisión de H y 29 después del retorno de una IRQ. El resultado final es 528.

Esta demostración conserva el testbench genérico histórico: reloj de 100 MHz y divisor UART parametrizado para 27 MHz (208 ciclos de simulación por bit). Se verifica el protocolo y la superposición del trabajo, sin usar sus tiempos absolutos como una medida de 115200 baudios en FPGA. El benchmark siguiente usa el reloj y divisor fraccional de la implementación física.

## Comparación controlada con polling

```bash
make benchmark
```

[program.S](../tests/uart_concurrencia/program.S) y [bench_tb.v](../tests/uart_concurrencia/bench_tb.v) usan el CPU de cada versión, el mismo periférico FPGA, 22,5 MHz y 115200/8N1. Instrucciones y datos tienen memoria ideal; se excluyen las esperas de Flash/SRAM SPI. Ambos programas ejecutan el mismo número de instrucciones antes de medir, para mantener la fase del generador UART; el test exige el mismo intervalo busy y la misma trama en ambos modos. El saludo queda fuera del intervalo y se mide una trama `H` junto con 96 instrucciones que calculan 528.

En polling se espera `tx_busy` y luego se calcula. En IRQ se calcula durante la transmisión y después se espera una bandera hasta terminar. El test valida los bytes del saludo y la trama, la suma, el número de instrucciones útiles y la restauración de `t0`.

| Métrica | Definición |
|---|---|
| Ciclos totales | EXECUTE de `bench_start` a EXECUTE de `bench_finish` |
| Espera | Ciclos con PC dentro de `[wait_start, wait_end)`, fuera de ISR |
| Trabajo útil durante TX | Instrucciones retiradas en el bucle de suma mientras `tx_busy=1` |
| Latencia IRQ | Petición UART hasta `interrupt_accepted` |
| Entrada ISR | Aceptación hasta EXECUTE de `isr_body`, incluidos guardado de `t0` y ajuste de SP |
| Salida ISR | EXECUTE de `isr_exit` hasta EXECUTE de MRET, incluidos restauración y ajuste de SP |
| Trama | Inicio real del start bit hasta fin de `tx_busy`; no incluye espera interna previa al start |

[Resultados regenerados](resultados.md). Las IRQ liberan al CPU para trabajo útil; no aumentan los baudios. La calculadora espera banderas de software y no constituye por sí sola una demostración de concurrencia.

Para abrir la vista del benchmark controlado:

```bash
gtkwave build/benchmark/v3/irq/uart.vcd tests/uart_concurrencia/uart.gtkw
```
