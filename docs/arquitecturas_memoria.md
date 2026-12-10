# Arquitecturas de memoria

| Versión | Banco lógico | Lectura de operandos | Coste aislado de 128 instrucciones | Pila / variables |
|---|---|---|---:|---|
| Base | Array de registros 32 × 32 | Dos lecturas combinacionales | 384 ciclos | SRAM externa |
| V3 | 32 × 32, 1RW síncrono | rs1 y rs2 en ciclos sucesivos | 640 | SRAM externa |
| V4 | 32 × 32, 1RW + 1R síncrono | rs1 y rs2 en paralelo | 512 | 32 × 32 cada una, M9K |
| V5 | 32 × 32, 1RW síncrono | Igual que V3 | 640 | 16 × 32 cada una, registros/CE |

```mermaid
flowchart LR
 subgraph uno[1RW: V3 y V5]
  A[rs1: ciclo A] --> M[Un puerto compartido]
  B[rs2: ciclo B] --> M
  D[rd: writeback] --> M
 end
 subgraph dos[1RW + 1R: V4]
  C[rs2 / rd] --> P[Puerto 1RW]
  E[rs1] --> Q[Puerto 1R]
  P --- R[Banco lógico común]
  Q --- R
 end
```

## Estados y escritura

Base mantiene FETCH_INSTR → WAIT_INSTR → EXECUTE, con WAIT_ALU_OR_MEM para memoria y desplazamientos. El banco convencional permite capturar ambos operandos sin estados de acceso síncrono adicionales.

V3/V5 solicitan rs1 en WAIT_INSTR; READ_RS2 captura rs1 y solicita rs2; READ_DONE captura rs2 antes de EXECUTE. V4 solicita ambos en WAIT_INSTR y los captura en READ_DONE. V3/V5 añaden dos ciclos por instrucción; V4 añade uno. Las esperas de memoria se suman a estos recorridos.

`rd` se escribe con `writeBack` en la etapa correspondiente. Los envoltorios enmascaran lecturas de x0 y suprimen sus escrituras. Los tests incluyen operandos distintos/iguales, destino igual a una fuente, dependencias inmediatas, cargas, saltos, CALL/RET y escrituras a x0 mediante ADDI/LUI/ADD/LW.

## M9K y macros OpenRAM

Las referencias OpenRAM capturan controles en flanco ascendente y realizan su acceso en el descendente. La adaptación M9K usa lectura síncrona y captura del resultado en el siguiente flanco ascendente, conservando la latencia arquitectónica de un ciclo.

`M9KMacros.v` utiliza `altsyncram` cuando Quartus define `FPGA_M9K`. Sin Quartus, el modelo funcional reproduce la interfaz síncrona. El modo SINGLE_PORT de V3/V5 utiliza un M9K. El banco V4 usa **dos M9K físicos**: el ancho de 32 bits en modo True Dual Port excede el ancho de un bloque. Con pila y variables, V4 suma cuatro M9K. El Fitter verifica la asignación real.

Las diez salidas de observación de V3–V5 son registros sombra actualizados en writeback. No añaden puertos de lectura al banco. Base conserva lecturas directas de su array. Estos recursos de depuración están incluidos en los resultados FPGA y deben tenerse en cuenta al comparar registros; no son una medida del área de una macro ASIC.

## Pila y variables

V4 usa dos memorias independientes de 128 B; V5 dos de 64 B. `SmallDataMemories.v` entrega lectura síncrona en un ciclo. En V5 cada palabra tiene habilitación de escritura con reloj común: no se construyen relojes con LUT. Estas memorias escriben palabra completa ante máscara no nula, como las referencias; el firmware utiliza SW.

El índice `[6:2]` en V4 y `[5:2]` en V5 produce alias dentro de sus ventanas. Los tests verifican primera/última palabra, todas las palabras, independencia, alias y escritura deshabilitada durante reset. No se añade protección de límites.

El firmware ajusta SP, buzón RX/TX y conversión decimal a cada mapa.

| Reserva | Base / V3 | V4 / V5 |
|---|---|---|
| Buzón: byte RX, RX_READY, TX_READY | `0x10000`, `0x10004`, `0x10008` | `0x410000`, `0x410004`, `0x410008` |
| Buffer decimal | `0x10040` | `0x410020` |
| Capacidad de variables | SRAM externa de 32 KiB | 128 B / 64 B |
| Pila observada / disponible | 32 B / SRAM compartida | 32 B / 128 B en V4; 32 B / 64 B en V5 |

El buffer guarda un dígito por palabra: ocho palabras (32 B) para el mayor producto aceptado, 99980001. En V5 ocupa `0x410020…0x41003F`, hasta el final de su ventana de 64 B. La verificación de tráfico confirma que estas reservas llegan a las memorias seleccionadas. La ISR guarda cuatro registros temporales (16 B), además de los marcos de llamada. El test observa tráfico efectivo a pila y variables y compara los registros antes/después de cada ISR. Nunca debe combinarse el firmware Base con el hardware V5: el buffer decimal ocuparía la ventana de pila y corrompería el buzón por alias. Esa combinación se conserva como regresión negativa.

V3 reduce la lógica del banco respecto a Base a cambio de lecturas seriales. V4 recupera un ciclo por instrucción con más bloques M9K. V5 mantiene el banco de un puerto y acelera los datos internos, pero usa más registros para sus pequeñas memorias. La capacidad interna y los aliases limitan los programas que pueden reutilizarse sin adaptar su mapa.

[Mapa completo](arquitectura.md) · [Fuentes originales](referencias.md) · [Recursos medidos](resultados.md).
