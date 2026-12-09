# GTKWave: calculadora con Flash y 23K256

Desde la carpeta `fpga_23k256`:

```bash
make sim_gtkwave
make wave
```

`sim_gtkwave` ensambla el firmware, simula los dos tops separados y genera `../build/femto_23k256/sim/calculator.fst`. El mismo ensayo prueba 12 operaciones con UART e IRQ, programando previamente la Flash en el modelo. No carga hardware ni utiliza la Pico real.

Vistas sobre la misma captura:

```bash
make wave             # CPU, registros, bus, IRQ, UART, SPI, SRAM y cargador
make wave_programmer  # fase inicial de grabación y verificación de Flash
make wave_ram         # configuración y prueba de la SRAM antes de iniciar CPU
```

Se conservan separadores similares al archivo test_femto2.gtkw de referencia. Los registros muestran sus nombres ABI y xN; a0 también tiene una vista ASCII. Las señales de control se muestran en binario y los buses en hexadecimal. FST es un formato de ondas que abre GTKWave, comprimido para evitar un VCD de gran tamaño. Los cambios sólo afectan al banco de pruebas, al guardado de ondas y a los comandos; no cambia el RTL ni los .sof.

## Leer la captura

1. `runtime_selected=0`: el top programador utiliza el bus; el CPU del otro top permanece en reset.
2. `runtime_selected=1` y `cpu_resetn=0`: el top de ejecución configura y prueba SRAM.
3. `cpu_resetn=1`: el CPU lee instrucciones desde Flash. Entra al programa y configura mtvec/mstatus.
4. RX presenta los caracteres de cada operación; irq_rx activa interrupt_request y después interrupt_accepted. La ISR usa la pila en 23K256.
5. TX devuelve eco, resultado y prompt; irq_tx aparece cuando termina de transmitir un carácter.

CPU state: 1 FETCH_INSTR, 2 WAIT_INSTR, 4 EXECUTE, 8 WAIT_ALU_OR_MEM. SPI unificado state: 0 IDLE, 1 CMD_ADDR, 2 TRANSFER, 3 DESELECT. No confundir los estados de ambos módulos ni con los estados del cargador o del test de SRAM.

La sección SPI compartido muestra un solo SCK/MOSI/MISO y dos CS. En ejecución, CS Flash es para instrucciones/constantes y CS RAM para pila/variables. El primer tramo contiene muchos accesos del test completo de SRAM; para estudiar instrucciones, localizar primero el flanco de subida de cpu_resetn y acercar allí.

Las ondas terminan al completar las 12 expresiones. Las memorias de los modelos no se vuelcan como arrays completos; se ven sus puertos y las transacciones, junto con los registros internos seleccionados del CPU.

La vista general queda situada cerca de la liberación del CPU (~184,968 ms); la vista RAM cerca de su arranque (~8,495 ms). Estos tiempos corresponden al firmware actual y a los divisores acelerados del test. Si se modifica el firmware o los retardos, localizar de nuevo los flancos de runtime_selected/cpu_resetn.
