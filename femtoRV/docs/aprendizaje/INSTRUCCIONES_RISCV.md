# Guía de instrucciones y pseudoinstrucciones de FemtoRV

Esta guía acompaña la rama `prueba/cpu-nueva`. Sirve para estudiar el ensamblador RV32 usado por el proyecto; no es una declaración de que todas las operaciones hayan sido verificadas en hardware.

## Diagrama del sistema

![Diagrama del sistema creado por Jhon](sistema_completo_jhon.drawio.png)

La imagen se conserva tal como fue creada. Representa el sistema con controladores SPI separados. La CPU nueva conserva su interfaz, pero cambia internamente la lectura de registros y la generación del cero de `x0`. La imagen no representa el controlador SPI unificado ni una implementación de FemtoRV ya cargada en la FPGA.

## Registros: imagen de referencia

![Cuadro 2.1 de registros RISC-V, del libro de Carlos Camargo](FemtoRV_registros.png)

Imagen extraída del cuadro 2.1, página 68 de [book.pdf](../../../Docs/book.pdf), correspondiente a la tabla compartida en la conversación.

**La parte `x0–x31` corresponde a los registros enteros de nuestra CPU.** La parte `f0–f31` corresponde a registros de coma flotante de otras extensiones: no están implementados en este FemtoRV. Aunque el pie de la imagen dice RV32I, esa parte de coma flotante no pertenece a RV32I básico.

## Cuadro de los 32 registros enteros

Todos tienen 32 bits. El nombre ABI es un alias del mismo registro físico: `t0` y `x5` no son dos registros diferentes.

| Registro | Nombre ABI | Uso por convención | Conservación entre llamadas |
|---|---|---|---|
| `x0` | `zero` | Constante cero; las escrituras se descartan. | Siempre cero. |
| `x1` | `ra` | Dirección de retorno de una llamada. | Caller. |
| `x2` | `sp` | Puntero de pila. | Callee; restaurarlo antes de retornar. |
| `x3` | `gp` | Puntero global, según el entorno y ABI. | Reservado por ABI; no usar como temporal general. |
| `x4` | `tp` | Puntero de hilo, según el entorno y ABI. | Reservado por ABI; no usar como temporal general. |
| `x5` | `t0` | Temporal. | Caller. |
| `x6` | `t1` | Temporal. | Caller. |
| `x7` | `t2` | Temporal. | Caller. |
| `x8` | `s0` / `fp` | Registro preservado; opcionalmente puntero de marco de pila. | Callee. |
| `x9` | `s1` | Registro preservado. | Callee. |
| `x10` | `a0` | Primer argumento y primer registro de resultado. | Caller. |
| `x11` | `a1` | Segundo argumento y segundo registro de resultado. | Caller. |
| `x12` | `a2` | Tercer argumento. | Caller. |
| `x13` | `a3` | Cuarto argumento. | Caller. |
| `x14` | `a4` | Quinto argumento. | Caller. |
| `x15` | `a5` | Sexto argumento. | Caller. |
| `x16` | `a6` | Séptimo argumento. | Caller. |
| `x17` | `a7` | Octavo argumento. | Caller. |
| `x18` | `s2` | Registro preservado. | Callee. |
| `x19` | `s3` | Registro preservado. | Callee. |
| `x20` | `s4` | Registro preservado. | Callee. |
| `x21` | `s5` | Registro preservado. | Callee. |
| `x22` | `s6` | Registro preservado. | Callee. |
| `x23` | `s7` | Registro preservado. | Callee. |
| `x24` | `s8` | Registro preservado. | Callee. |
| `x25` | `s9` | Registro preservado. | Callee. |
| `x26` | `s10` | Registro preservado. | Callee. |
| `x27` | `s11` | Registro preservado. | Callee. |
| `x28` | `t3` | Temporal. | Caller. |
| `x29` | `t4` | Temporal. | Caller. |
| `x30` | `t5` | Temporal. | Caller. |
| `x31` | `t6` | Temporal. | Caller. |

- **Caller:** quien llama debe guardar el valor si lo necesita después de llamar; la función llamada puede modificarlo. Por ejemplo, una función que hará otro `call` normalmente necesita guardar su propio `ra`.
- **Callee:** la función llamada debe devolverlo con el mismo valor que tenía al entrar; si lo modifica, debe guardarlo y restaurarlo.
- Estas son convenciones de software: el hardware no guarda ni restaura automáticamente `ra`, `sp` ni los registros `s` al ejecutar una llamada.
- Excepto `x0`, los registros enteros no tienen tipos rígidos: pueden contener números, direcciones o máscaras. El uso especial de `sp`, `ra` y los demás lo establece la convención.
- Una interrupción no es una llamada normal: la ISR debe preservar el contexto que pueda alterar; el hardware de este núcleo guarda la dirección de continuación en `mepc`, no todo el banco general.

El firmware de demostración actual usa `gp` como base de UART. Es una elección de ese ejemplo, no el uso estándar de `gp` en un programa que siga toda la ABI.

El `PC` y los CSR como `mtvec`, `mepc` y `mstatus` son registros separados del banco `x0–x31`. En esta implementación, `PC`, `mtvec` y `mepc` tienen 24 bits; `mstatus` guarda internamente solo el bit MIE. La tabla de CSR aparece más adelante.

Ejemplos de alias y contenido:

```asm
li t0, 10          # Escribe x5.
li t1, 13          # Escribe x6.
add t2, t0, t1     # x7 = x5 + x6 = 23.
la a0, mensaje    # x10 contiene una dirección, no los caracteres.
call putstring   # Guarda el retorno en ra/x1; expansión sujeta al enlazado.
```

## Cómo leer las tablas

- **Instrucción real:** tiene una codificación máquina que ejecuta la CPU.
- **Pseudoinstrucción:** abreviatura del ensamblador; puede producir una o varias instrucciones reales. No siempre ocupa más de una instrucción.
- `rd`: registro destino; `rs1`, `rs2`: registros fuente; `imm`: inmediato; `etiqueta`: dirección que resuelve el ensamblador/enlazador.
- `x0` y `zero` nombran el mismo registro, que siempre devuelve cero. `ra=x1`, `sp=x2`, `t0=x5`, `t1=x6`, `t2=x7`, `a0=x10`.
- El símbolo **PC** de las descripciones es la dirección de la instrucción que se está ejecutando.
- La aritmética entera produce resultados de 32 bits. Las comparaciones con signo interpretan esos bits como complemento a dos.
- Los ejemplos de memoria suponen una dirección válida en el registro base. `lw t0, 4(sp)` significa leer en `sp + 4`, no cambiar `sp`.
- Los ejemplos usan RV32I sin instrucciones comprimidas: cada instrucción real ocupa 4 bytes. Su duración no tiene por qué ser un ciclo; la memoria SPI puede introducir esperas.

## Instrucciones reales: aritmética, lógica y comparación

| Instrucción | Descripción | Sintaxis / ejemplo | Operación del ejemplo |
|---|---|---|---|
| `add` | Suma dos registros. | `add t0, t1, t2` | `t0 = t1 + t2` |
| `addi` | Suma un inmediato con signo. | `addi t0, t1, 3` | `t0 = t1 + 3` |
| `sub` | Resta dos registros. | `sub t0, t1, t2` | `t0 = t1 - t2` |
| `and` | AND bit a bit. | `and t0, t1, t2` | `t0 = t1 AND t2` |
| `andi` | AND con inmediato extendido con signo. | `andi t0, t1, 0x200` | Conserva el bit 9 de `t1`. |
| `or` | OR bit a bit. | `or t0, t1, t2` | `t0 = t1 OR t2` |
| `ori` | OR con inmediato extendido con signo. | `ori t0, t1, 8` | Fuerza el bit 3 a uno en el resultado. |
| `xor` | XOR bit a bit. | `xor t0, t1, t2` | `t0 = t1 XOR t2` |
| `xori` | XOR con inmediato extendido con signo. | `xori t0, t1, -1` | Invierte los 32 bits de `t1`. |
| `slt` | Menor que, con signo. | `slt t0, t1, t2` | `t0 = 1` si `t1 < t2`; si no, cero. |
| `sltu` | Menor que, sin signo. | `sltu t0, t1, t2` | Comparación unsigned; resultado 0 o 1. |
| `slti` | Menor que un inmediato, con signo. | `slti t0, t1, 10` | `t0 = 1` si `t1 < 10`. |
| `sltiu` | Comparación sin signo con inmediato extendido con signo. | `sltiu t0, t1, 1` | `t0 = 1` únicamente si `t1 = 0`. |

En RV32, los inmediatos de `addi`, `andi`, `ori`, `xori`, `slti` y `sltiu` tienen 12 bits y extensión de signo. Para evitar ambigüedades, usa valores entre −2048 y 2047. El sufijo `u` de `sltiu` no convierte el inmediato en un campo de 12 bits sin signo.

## Instrucciones reales: desplazamientos

| Instrucción | Descripción | Ejemplo | Operación |
|---|---|---|---|
| `sll` | Desplaza a la izquierda; entra cero. | `sll t0, t1, t2` | Usa `t2[4:0]` como cantidad. |
| `slli` | Izquierda con cantidad inmediata. | `slli t0, t1, 2` | Desplaza 2 posiciones; equivale a multiplicar por 4 módulo 2³². |
| `srl` | Derecha lógica; entra cero. | `srl t0, t1, t2` | Usa `t2[4:0]`. |
| `srli` | Derecha lógica inmediata. | `srli t0, t1, 8` | Descarta el byte inferior. |
| `sra` | Derecha aritmética; replica el signo. | `sra t0, t1, t2` | Conserva el signo al desplazar. |
| `srai` | Derecha aritmética inmediata. | `srai t0, t1, 1` | Desplaza una posición replicando el bit 31. |

La cantidad inmediata está entre 0 y 31. Esta CPU implementa los desplazamientos mediante un proceso secuencial; pueden necesitar varios ciclos.

## Instrucciones reales: constantes y direcciones

| Instrucción | Descripción | Ejemplo | Resultado |
|---|---|---|---|
| `lui` | Coloca el inmediato de 20 bits en `[31:12]`; pone `[11:0]` en cero. | `lui t0, 0x400` | `t0 = 0x00400000` |
| `auipc` | Suma al PC el inmediato desplazado 12 bits. | `auipc t0, 0x1` | Si la instrucción está en `0x20`, `t0 = 0x1020`. |

**Ambas son reales.** `lui` no suma el PC; `auipc` sí. Ninguna de ellas lee datos de memoria.

## Instrucciones reales: lecturas y escrituras

| Instrucción | Descripción | Ejemplo | Aplicación |
|---|---|---|---|
| `lb` | Lee un byte y extiende su signo a 32 bits. | `lb t0, 0(t1)` | Un byte `0xFF` produce `0xFFFFFFFF`. |
| `lbu` | Lee un byte y completa con ceros. | `lbu a0, 0(t2)` | Lee un carácter; `0xFF` produce `0x000000FF`. |
| `lh` | Lee 16 bits y extiende el signo. | `lh t0, 2(t1)` | Medio dato con signo. |
| `lhu` | Lee 16 bits y completa con ceros. | `lhu t0, 2(t1)` | Medio dato sin signo. |
| `lw` | Lee una palabra de 32 bits. | `lw t0, 0(t1)` | Leer datos, estado UART o recuperar un registro de la pila. |
| `sb` | Escribe el byte inferior del registro. | `sb t0, 0(t1)` | Debe modificar solo el byte seleccionado. |
| `sh` | Escribe los 16 bits inferiores. | `sh t0, 2(t1)` | Debe modificar solo los dos bytes seleccionados. |
| `sw` | Escribe los 32 bits del registro. | `sw ra, 0(sp)` | Guardar un registro en la pila o escribir un periférico. |

La dirección efectiva es `rs1 + imm`. `lw/sw` deben usarse con direcciones múltiplo de 4 y `lh/lhu/sh` con direcciones múltiplo de 2. No asumir soporte para accesos desalineados que crucen palabras.

La dirección determina el dispositivo: una carga puede leer Flash, RAM o UART. **El soporte en la CPU no garantiza que el controlador externo respete todos los accesos.** En particular, hay limitaciones pendientes con máscaras de escritura por byte en las variantes SPI revisadas.

## Instrucciones reales: saltos

| Instrucción | Descripción | Ejemplo | Condición / efecto |
|---|---|---|---|
| `beq` | Salta si son iguales. | `beq t0, t1, fin` | `t0 == t1` |
| `bne` | Salta si son diferentes. | `bne t0, t1, bucle` | `t0 != t1` |
| `blt` | Salta si es menor, con signo. | `blt t0, t1, menor` | Comparación signed. |
| `bge` | Salta si es mayor o igual, con signo. | `bge t0, t1, mayor` | Comparación signed. |
| `bltu` | Salta si es menor, sin signo. | `bltu t0, t1, menor` | Comparación unsigned. |
| `bgeu` | Salta si es mayor o igual, sin signo. | `bgeu t0, t1, mayor` | Comparación unsigned. |
| `jal` | Salta y guarda `PC + 4` en `rd`. | `jal ra, funcion` | Llamada directa; `jal zero, fin` descarta el retorno. |
| `jalr` | Salta a `(rs1 + imm) & ~1` y guarda `PC + 4`. | `jalr zero, 0(ra)` | Retorna al llamador, sin guardar otro enlace. |

Las ramas condicionales tienen alcance aproximado de ±4 KiB y `jal` de ±1 MiB. Las pseudoinstrucciones de llamada permiten resolver distancias mayores. Este núcleo no implementa la extensión comprimida: los destinos de código deben permanecer alineados a 4 bytes.

## Instrucciones reales: acceso a CSR y retorno de interrupción

| Instrucción real | Descripción | Ejemplo | Efecto |
|---|---|---|---|
| `csrrw` | Lee un CSR y lo reemplaza con un registro. | `csrrw t0, mtvec, t1` | `t0` recibe el valor previo y `mtvec` recibe `t1`. |
| `csrrs` | Lee un CSR y activa los bits de una máscara. | `csrrs t0, mstatus, t1` | Valor nuevo = anterior OR máscara. |
| `csrrc` | Lee un CSR y limpia los bits de una máscara. | `csrrc t0, mstatus, t1` | Valor nuevo = anterior AND NOT máscara. |
| `csrrwi` | Reemplaza un CSR usando inmediato sin signo de 5 bits. | `csrrwi zero, mstatus, 8` | Descarta la lectura y escribe la máscara indicada. |
| `csrrsi` | Activa bits usando inmediato sin signo de 5 bits. | `csrrsi zero, mstatus, 8` | Activa MIE y descarta la lectura. |
| `csrrci` | Limpia bits usando inmediato sin signo de 5 bits. | `csrrci zero, mstatus, 8` | Desactiva MIE y descarta la lectura. |
| `mret` | Retorno desde la rutina de interrupción. | `mret` | En este núcleo: selecciona `mepc` para el PC y limpia `mcause`. |

Las seis instrucciones CSR pertenecen a **Zicsr**; `mret` pertenece a la arquitectura privilegiada. No confundirlas con RV32I básico ni asumir un sistema privilegiado completo en este núcleo.

CSR implementados en esta rama:

| CSR | Dirección | Implementación local | Acceso por instrucciones CSR |
|---|---|---|---|
| `mstatus` | `0x300` | Un bit interno, MIE, visible en el bit 3. | Lectura y escritura. |
| `mtvec` | `0x305` | Dirección de ISR de 24 bits. | Lectura y escritura. |
| `mepc` | `0x341` | Dirección de continuación de 24 bits. | Lectura; lo actualiza el hardware al aceptar una interrupción. |
| `mcause` | `0x342` | Una bandera interna visible en el bit 31. | Lectura; la actualiza el hardware. No guarda un código completo de causa. |
| `cycle` | `0xC00` | Parte baja de `cycles[63:0]`. | Lectura. |
| `cycleh` | `0xC80` | Parte alta de `cycles[63:0]`. | Lectura. |

`interrupt_request` sigue sin conectar en `femto.v`. Habilitar MIE por software no crea una petición. Además, el RTL reconoce `interrupt_return` mediante `isSYSTEM & funct3Is[0]`, sin verificar toda la codificación de `mret`. No usar `ecall` o `ebreak` suponiendo que generan excepciones correctas.

## Pseudoinstrucciones: equivalencias y uso

Las expansiones siguientes se refieren a RV32I sin extensiones adicionales que permitan abreviarlas. La relajación del enlazador puede cambiar la secuencia final.

| Pseudoinstrucción | Descripción / ejemplo de uso | Instrucción o instrucciones reales |
|---|---|---|
| `nop` | No modifica registros: `nop`. | `addi zero, zero, 0` |
| `mv rd, rs` | Copia: `mv t0, a0`. | `addi t0, a0, 0` |
| `li rd, imm` | Carga un valor, no una dirección de memoria: `li t0, 10`. | Para este ejemplo: `addi t0, zero, 10`. Para valores mayores: normalmente `lui` y `addi`; ver ejemplos abajo. |
| `la rd, etiqueta` | Carga una dirección: `la t0, isr`. No lee el contenido de `isr`. | En nuestro enlazado habitual no PIC: `auipc` y `addi`, con reubicaciones relativas al PC. En PIC puede utilizar la GOT y una carga. |
| `lla rd, etiqueta` | Dirección local relativa al PC. | `auipc` y `addi`, con reubicaciones relativas. |
| `not rd, rs` | Invierte bits: `not t0, t1`. | `xori t0, t1, -1` |
| `neg rd, rs` | Cambia el signo: `neg t0, t1`. | `sub t0, zero, t1` |
| `seqz rd, rs` | Produce 1 si el registro es cero. | `sltiu rd, rs, 1` |
| `snez rd, rs` | Produce 1 si es distinto de cero. | `sltu rd, zero, rs` |
| `sltz rd, rs` | Produce 1 si es negativo. | `slt rd, rs, zero` |
| `sgtz rd, rs` | Produce 1 si es positivo. | `slt rd, zero, rs` |
| `beqz rs, etiqueta` | Salta si es cero: `beqz a0, fin`. | `beq a0, zero, fin` |
| `bnez rs, etiqueta` | Salta si no es cero: `bnez t1, espera`. | `bne t1, zero, espera` |
| `bltz rs, etiqueta` | Salta si es negativo. | `blt rs, zero, etiqueta` |
| `bgez rs, etiqueta` | Salta si es mayor o igual a cero. | `bge rs, zero, etiqueta` |
| `blez rs, etiqueta` | Salta si es menor o igual a cero. | `bge zero, rs, etiqueta` |
| `bgtz rs, etiqueta` | Salta si es mayor que cero. | `blt zero, rs, etiqueta` |
| `bgt rs1, rs2, etiqueta` | Mayor que con signo. | `blt rs2, rs1, etiqueta` |
| `ble rs1, rs2, etiqueta` | Menor o igual con signo. | `bge rs2, rs1, etiqueta` |
| `bgtu rs1, rs2, etiqueta` | Mayor que sin signo. | `bltu rs2, rs1, etiqueta` |
| `bleu rs1, rs2, etiqueta` | Menor o igual sin signo. | `bgeu rs2, rs1, etiqueta` |
| `j etiqueta` | Salto sin guardar retorno: `j fin`. | `jal zero, fin` |
| `jr rs` | Salto indirecto sin retorno. | `jalr zero, 0(rs)` |
| `ret` | Retorna usando `ra`. | `jalr zero, 0(ra)` |
| `call funcion` | Llama y guarda retorno en `ra`: `call putchar`. | Habitualmente `auipc ra, ...` y `jalr ra, ...(ra)`; puede relajarse a `jal ra, funcion`. |
| `tail funcion` | Salta a otra función conservando el retorno del llamador. | Habitualmente `auipc t1, ...` y `jalr zero, ...(t1)`; puede relajarse a `jal zero, funcion`. Usa `t1` como temporal en esta expansión. |
| `csrr rd, csr` | Lee un CSR: `csrr t0, mstatus`. | `csrrs t0, mstatus, zero` |
| `csrw csr, rs` | Escribe un CSR y descarta el valor anterior: `csrw mtvec, t0`. | `csrrw zero, mtvec, t0` |
| `csrs csr, rs` | Activa bits desde un registro. | `csrrs zero, csr, rs` |
| `csrc csr, rs` | Limpia bits desde un registro. | `csrrc zero, csr, rs` |
| `csrwi csr, imm` | Escribe un inmediato de 0 a 31. | `csrrwi zero, csr, imm` |
| `csrsi csr, imm` | Activa bits: `csrsi mstatus, 8`. | `csrrsi zero, mstatus, 8` |
| `csrci csr, imm` | Limpia bits: `csrci mstatus, 8`. | `csrrci zero, mstatus, 8` |
| `rdcycle rd` | Lee los 32 bits bajos del contador. | `csrrs rd, cycle, zero` |
| `rdcycleh rd` | Lee los 32 bits altos del contador. | `csrrs rd, cycleh, zero` |

**Importante:** `csrsi` es una pseudoinstrucción; la instrucción real es `csrrsi`, con `rd = zero` para descartar el valor anterior. No todas las pseudoinstrucciones se expanden en dos instrucciones.

## Ejemplos de expansión paso a paso

### `li`: carga de un inmediato

```asm
li t0, 10
# Equivalencia:
addi t0, zero, 10

li t0, 0x12345000
# Basta una instrucción:
lui t0, 0x12345

li t0, 0x12345678
# Dos instrucciones:
lui  t0, 0x12345
addi t0, t0, 0x678

li t0, 0x12345800
# 0x800 no cabe como inmediato positivo de 12 bits con signo:
lui  t0, 0x12346
addi t0, t0, -2048
```

No dividir una constante mecánicamente en dos partes: el inmediato de `addi` tiene signo y puede exigir ajustar la parte alta.

### `la`: carga de la dirección de una etiqueta

```asm
la t0, isr

# Expansión habitual sin PIC; el enlazador calcula los desplazamientos:
.Ldir_isr:
    auipc t0, %pcrel_hi(isr)
    addi  t0, t0, %pcrel_lo(.Ldir_isr)
```

La referencia baja corresponde a la etiqueta del `auipc`. Las dos instrucciones juntas construyen la dirección. No suponer que la dirección de `isr` es siempre `0x10`: depende de la posición final del código.

### Configurar interrupciones

```asm
la    t0, isr         # Pseudo: normalmente auipc + addi
csrw  mtvec, t0       # Pseudo: csrrw zero, mtvec, t0
csrsi mstatus, 8      # Pseudo: csrrsi zero, mstatus, 8

isr:
    addi s2, s2, 1   # Real
    mret             # Real; retorno implementado de forma simplificada
```

La secuencia solo prepara la CPU. La entrada `interrupt_request` necesita una fuente conectada para provocar la atención. Una ISR real también debe conservar los registros generales que modifique cuando corresponda.

### Espera de la UART que usa nuestro firmware

```asm
li t0, 1 << 9               # Máscara del bit tx_busy
espera:
    lw   t1, 16(gp)         # Lee estado; gp = 0x00400000
    and  t1, t1, t0         # Conserva el bit 9
    bnez t1, espera         # Pseudo: bne t1, zero, espera
```

Esto es polling: consultar repetidamente el estado. Conectar una interrupción externa no elimina este bucle por sí solo.

## Directivas: no son instrucciones ni pseudoinstrucciones

| Directiva | Para qué sirve | Ejemplo |
|---|---|---|
| `.section .text` | Selecciona la sección de código. | `.section .text` |
| `.section .rodata` | Selecciona datos de solo lectura por convención. | `.section .rodata` |
| `.global` / `.globl` | Exporta un símbolo al enlazador. | `.global _start` |
| `.equ` | Define una constante de ensamblado. | `.equ UART_BASE, 0x00400000` |
| `.byte` | Emite bytes en la imagen. | `.byte 0x48, 0x69` |
| `.word` | Emite valores de 32 bits en esta herramienta. | `.word 0x12345678` |
| `.ascii` | Emite caracteres sin terminador implícito. | `.ascii "Hola"` |
| `.asciz` | Emite caracteres seguidos de un byte cero. | `.asciz "Hello World\n"` |
| `.option norelax` | Desactiva relajaciones para una región de código. | `.option norelax` |

Una etiqueta como `isr:` nombra una posición; no ejecuta una operación. `.rodata` no decide por sí sola qué chip guarda los datos: eso lo establecen el script de enlazado y el mapa de memoria.

## Cómo ver las instrucciones reales de tu programa

```bash
# Con el ELF generado por tus herramientas:
riscv64-unknown-elf-objdump -d -M no-aliases ruta/al/programa.elf
```

`no-aliases` evita que el desensamblador vuelva a mostrar abreviaturas como `li`, `mv`, `ret` o `csrsi`. Examina el **ELF enlazado** para observar la expansión final de `la` y `call`; un `.o` todavía contiene reubicaciones pendientes.

`make sim` usa `firmware_flash.hex` existente y no reconstruye el ensamblador. `make sim_instrucciones` sí ensambla `firmware/asm/aprendizaje.S`. La prueba `python3 scripts/verify_cpu_uart.py` reconstruye `uart_full_demo.S` y `putchar.S` en un directorio temporal.

## Alcance de esta CPU y fuentes

La CPU contiene decodificación para las familias enteras mostradas y un subconjunto CSR/retorno. No tiene multiplicación/división de la extensión M ni coma flotante. El multiplicador que aparece en otras partes del repositorio es un periférico distinto y no habilita instrucciones `mul/div` en la CPU.

No usar `fence`, `fence.i`, `ecall`, `ebreak`, instrucciones atómicas o privilegiadas adicionales suponiendo que su comportamiento arquitectónico esté implementado. `fence.i` pertenece a Zifencei. Las pruebas realizadas hasta ahora comprueban el demo UART y lecturas de `x0`, no toda la ISA.

Fuentes para contrastar y ampliar:

- [CPU de esta rama](../../OpenLane/src/femtorv32_quark_un_irq.v): implementación concreta, incluidos sus límites.
- [Programa UART](../../firmware/asm/uart_full_demo.S) y [putchar](../../firmware/asm/putchar.S): ejemplos ejecutados en nuestra simulación.
- [Especificación oficial RV32I](https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html): semántica de instrucciones enteras.
- [Especificación oficial Zicsr](https://docs.riscv.org/reference/isa/v20260120/unpriv/zicsr.html): operaciones de acceso a CSR.
- [Manual de ensamblador RISC-V](https://github.com/riscv-non-isa/riscv-asm-manual/blob/main/src/asm-manual.adoc): pseudoinstrucciones, reubicaciones y relajación.
