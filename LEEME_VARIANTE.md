# Primera integración del CPU nuevo

Se conserva la etapa previa y sus ediciones locales de ensamblador/GTKWave. No sustituye la rama desarrollo/cpu-irq.

```bash
cd femtoRV
python3 scripts/verify_cpu_uart.py --iverilog /usr/bin/iverilog --vvp /usr/bin/vvp
```

La regresión comprueba un ejemplo UART y su cadencia efectiva; no certifica toda la ISA, interrupciones ni baud nominal. Consultar docs/VALIDACION.md para el resultado real en la instantánea exportada.

El Makefile principal de esta exportación regenera firmware y ondas bajo build/. El Makefile anterior se conserva como Makefile.legacy; no se modificó RTL. También puede usarse make test o make sim.
