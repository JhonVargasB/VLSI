# 23K256: configuración, prueba independiente e integración FemtoRV

Placa RZ301 / Cyclone IV EP4CE10E22C8. Se generan tres proyectos Quartus y tres .sof independientes. **No se han cargado en la FPGA.**

| Proyecto | Top Verilog | Función |
|---|---|---|
| sram23k256_probe | sram23k256_probe_top | Configura y prueba la SRAM sin CPU; mantiene la Flash deseleccionada. |
| flash_programmer | flash_programmer_top | Carga y verifica el programa en Flash; sin CPU y sin seleccionar SRAM. |
| femto_23k256 | femto_23k256_top | Sólo ejecución desde Flash, configuración/prueba SRAM y calculadora UART con pila/datos en 23K256. |

## Cableado

| 23K256, pin del chip | Señal | FPGA | Contacto de placa |
|---|---|---|---|
| 1 | /CS | **73** | **P2 pin 13** |
| 2 | SO / MISO | 75 | P2 pin 11, compartido con DO de Flash |
| 3 | NC | — | Sin conectar |
| 4 | VSS | GND | Masa común |
| 5 | SI / MOSI | 77 | P2 pin 9, compartido con DI de Flash |
| 6 | SCK | **80** | **P2 pin 8**, compartido con CLK de Flash |
| 7 | /HOLD | 3,3 V | Mantener alto |
| 8 | VCC | 3,3 V | P2 pin 3 o 4 |

La Flash conserva /CS en FPGA83/P2-7. Las dos memorias comparten SCK, MOSI y MISO, pero sus CS son independientes y nunca se seleccionan juntas. FPGA73 también llega a una entrada de la SDRAM de placa; esta SDRAM no se utiliza. No reutilizar FPGA74: sigue siendo UART RX.

UART: FPGA76/P2-10 → Pico GP1/RX, pin físico2; Pico GP0/TX, pin físico1 → FPGA74/P2-12; GND común. Se conservan 115200, 8N1 y niveles de 3,3 V. La Pico usa USB para su consola. No se utiliza DB9/MAX3232.

Además de MISO/MOSI, conectar **SCK, CS, alimentación, GND y HOLD**. La SRAM 23K256 no tiene el pin /WP de una Flash; su pin3 es NC.

## Primera etapa: periférico autónomo de prueba

`SRAM23K256SPI.v` envía SPI modo0, MSB primero. `SRAM23K256Probe.v` ejecuta:

1. Espera inicial de un segundo en hardware.
2. WRSR: `01 40`, configura modo secuencial.
3. RDSR: `05 00`; exige recibir exactamente `40`.
4. Escribe/lee cuatro bytes desde 0x001E, cruzando una página de 32 bytes.
5. Escribe/lee desde 0x7FFE, comprobando el retorno 0x7FFF→0x0000.
6. Escribe las 8192 palabras de los 32 KiB con el patrón A, luego lee y verifica todas.
7. Repite con el patrón B, complemento de A.
8. Informa PASS. Repite sólo el mensaje una vez por segundo; no repite las escrituras.

**La prueba escribe toda la SRAM.** Es una memoria volátil y el test se ejecuta antes de que el CPU pueda utilizarla. La prueba independiente no borra ni programa la Flash: su CS permanece alto.

La configuración se vuelve a efectuar tras cada reset del diseño; no depende de que otro dispositivo haya dejado previamente la SRAM en modo secuencial. No se usa WREN ni se espera un JEDEC de esta SRAM.

Con el monitor UART debe verse:

```text
23K256 START
MODE 40 OK
BOUNDARY OK
PASS A 32768 BYTES
PASS B 32768 BYTES
23K256 PASS
```

El display termina en `600D`; LED3 indica PASS. Ante fallo muestra E0xx y LED4 se enciende:

| Código | Significado |
|---|---|
| 01 | El registro de estado no devuelve 40 |
| 02 | Fallo en cruce de página o final de capacidad |
| 03 | Fallo en verificación del patrón A |
| 04 | Fallo en verificación del patrón B |

La línea de error incluye la dirección donde falló. Para esta primera prueba ejecutar [pico_monitor_23k256.py](pico_monitor_23k256.py) en la Pico; el cliente interactivo de calculadora no es el monitor de esta etapa porque espera un prompt `> `.

## Segunda etapa: calculadora con RAM externa

La carga de firmware y la ejecución están separadas en dos diseños físicos:

1. Cargar `flash_programmer.sof`. El top `flash_programmer_top.v` contiene exclusivamente el cargador, su imagen de firmware y los módulos de reloj, UART y display. Mantiene la SRAM deseleccionada. Compara la imagen, borra/programa el primer sector de Flash si es necesario y verifica todos los bytes. Termina en `FLASH READY` y display `600D`; queda detenido sin ejecutar el programa.
2. Cargar `femto_23k256.sof`. La Flash conserva el programa al cambiar el .sof. Este top no instancia `FlashFirmwareLoader` ni `FirmwareImage`: no contiene una copia del firmware y no puede repararla automáticamente. Configura y verifica la SRAM antes de liberar al CPU; el CPU lee las instrucciones ya grabadas en Flash.
3. Para reiniciar o volver a cargar el .sof de ejecución, no hace falta repetir la programación de Flash. Cuando cambie el ensamblador, ejecutar `make compile_programmer`, cargar el programador y después el .sof de ejecución. Si el RTL no cambia, el .sof de ejecución puede reutilizarse.

El programador se usa con el monitor UART Pico; después de cargar el sistema de ejecución se utiliza el cliente de calculadora. Los dos .sof emplean los mismos pines. No deben conectarse dos maestros SPI externos simultáneamente.

Después, un único `UnifiedSPI23K256` controla los dos CS. Usa 24 bits de dirección para Flash y 16 para SRAM. No envía `06` a la RAM. Durante una operación parcial de escritura conserva los bytes no seleccionados mediante una lectura/modificación/escritura, manteniendo busy durante toda la operación. Se verificaron las 16 máscaras de byte, incluida la máscara cero sin transferencia. Las escrituras SW completas no requieren esa lectura previa.

| Destino CPU | Dirección |
|---|---|
| Flash de programa | Ventana 0x0000xxxx; imagen desde 0 |
| 23K256 | 0x00010000–0x00017FFF, 32 KiB |
| Pila inicial | sp=0x00018000; crece hacia abajo |
| Buzón RX/TX | 0x00010000, 0x00010004 y 0x00010008 |
| Buffer decimal | Desde 0x00010040 |
| UART DATA | 0x00400008 |
| UART CTRL/STATUS | 0x00400010 |

El decodificador conserva la ventana de 64 KiB por bits altos; la mitad 0x00018000–0x0001FFFF es un alias por la capacidad física de 32 KiB. No usarla para datos distintos. sp señala el límite exclusivo superior y la primera reserva resta espacio antes de acceder. El firmware conserva la recepción/transmisión por IRQ, el control de flujo por eco y las cuatro operaciones de la calculadora.

Los mensajes de arranque añaden el test de SRAM antes de:

```text
CALC 23K256 IRQ
0..9999: + - * / (entera)
> 
```

Para el sistema integrado sirve el cliente Pico [pico_calculadora.py](pico_calculadora.py) o `pico/Prueba01/main.py` del repositorio. Detener el monitor anterior y ejecutar el cliente; introducir `12+3`, por ejemplo. La Pico envía cada carácter sólo después de recibir el eco del anterior.

Si falla la prueba de SRAM, el CPU permanece detenido. El diseño de ejecución presupone que la Flash contiene firmware válido; no comprueba su contenido antes de ejecutarlo. En el sistema integrado un fallo SRAM muestra E1xx; durante la prueba se muestra B2xx. Una vez arrancado, se conservan las vistas del PC y registros; vista7 muestra el último resultado en hexadecimal, LED1 CPU activo, LED2 actividad TX, LED3 cálculo correcto y LED4 error.

## Relojes y bus compartido

- Oscilador de placa: 50 MHz, FPGA23.
- PLL: CPU/UART a 22,5 MHz.
- Configuración/prueba SRAM y cargador Flash: SCK 703,125 kHz, divisor de semiperíodo16.
- Operación normal Flash/SRAM: SCK 5,625 MHz, divisor de semiperíodo2.
- FPGA99/P3-12 mantiene el reloj de observación de 703,125 kHz; no es el reloj del CPU.

En el diseño de ejecución, la entrega del bus prueba SRAM→CPU ocurre con CS altos y SCK bajo. Las salidas MISO comparten un net y cada chip deja de conducir al deseleccionarse. No se necesita un pin adicional de interrupción para la SRAM: el controlador devuelve busy al CPU. Las IRQ siguen siendo las de UART y la entrada externa existente.

## Simulación y compilación

Desde esta carpeta:

```bash
make unit            # controlador, divisores1/2/3, máscaras y arbitraje
make sim_probe       # capacidad completa y cinco fallos inyectados
make sim_system      # programa Flash con el top cargador y después ejecuta el otro top
make sim             # todas las anteriores
make compile_probe   # genera sram23k256_probe.sof
make compile_programmer # genera flash_programmer.sof con la imagen ASM
make compile_system  # genera femto_23k256.sof sin cargador
```

El test integrado carga primero la Flash con flash_programmer_top, mantiene su contenido y cambia al top de ejecución. Las simulaciones usan modelos independientes de Flash y SRAM sobre el mismo MISO. El modelo SRAM reproduce modo byte/página/secuencial, 16 bits de dirección, envolvimiento de 32 KiB y rechaza WREN o tramas de longitud incorrecta. La prueba de capacidad es completa también en simulación; se acelera sólo el divisor SPI a 1, resultando SCK de 11,25 MHz a reloj nominal22,5 MHz. Los .sof usan divisor16 para el test inicial.

Fallos simulados: MISO atascado en0, atascado en1, configuración ignorada, bit de dirección perdido y corrupción de datos. Todos deben detectarse. La calculadora comprueba las 12 expresiones anteriores, 67 caracteres RX y restauración de t0/t1/t2/t3/sp durante las interrupciones.

## Archivos para abrir en Quartus

Rutas relativas a la raíz femtoRV:

- `build/sram23k256_probe/quartus/sram23k256_probe.qpf`.
- `build/sram23k256_probe/quartus/output_files/sram23k256_probe.sof`.
- `build/flash_programmer/quartus/flash_programmer.qpf`.
- `build/flash_programmer/quartus/output_files/flash_programmer.sof`.
- `build/femto_23k256/quartus/femto_23k256.qpf`.
- `build/femto_23k256/quartus/output_files/femto_23k256.sof`.

No se ejecuta quartus_pgm desde ningún Makefile. Cuando se decida hacer la prueba física, seleccionar el .sof de prueba si se quiere comprobar la RAM, después flash_programmer.sof para grabar el programa y finalmente femto_23k256.sof para ejecutarlo; comprobar que hay una sola fila JTAG y que la casilla Program/Configure corresponde al archivo elegido.

## Referencia

[Microchip 23A256/23K256, DS20002100H](https://ww1.microchip.com/downloads/aemDocuments/documents/MPD/ProductDocuments/DataSheets/23A256-23K256-256-Kbit-SPI-Bus-Low-Power-Serial-SRAM-DS20002100.pdf): READ03, WRITE02, RDSR05, WRSR01, dirección de 16 bits y modo secuencial40. Esta entrega prepara RTL para FPGA; la conexión física del chip y su verificación en placa quedan pendientes de cargar esos archivos.

La simulación integrada conserva la misma memoria Flash al cambiar entre los dos tops. Exige una programación completa por el cargador y prohíbe cualquier comando distinto de READ (03) desde el diseño de ejecución, incluso durante la preparación de la SRAM.

## Ondas GTKWave

Desde esta carpeta, ejecutar `make sim_gtkwave` y después `make wave`. La captura usa FST comprimido y el formato de separadores de la vista anterior; incluye registros ABI/xN, CPU, interrupciones/CSR, UART, bus CPU y bus SPI compartido. `make wave_programmer` y `make wave_ram` abren vistas específicas de la misma captura. Instrucciones en [gtkwave/LEEME.md](gtkwave/LEEME.md).
