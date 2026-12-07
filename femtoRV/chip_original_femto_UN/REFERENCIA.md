# Base original fija de Femto UN

Esta carpeta separa la referencia original de los experimentos. No usa los archivos modificados de las otras carpetas del proyecto.

## Versión conservada

- Repositorio: https://github.com/cicamargoba/femto_UN
- Commit fijo: `f15fccd61c0d7f772b568227f1c214a571f5258e`.
- Consulta directa: https://github.com/cicamargoba/femto_UN/tree/f15fccd61c0d7f772b568227f1c214a571f5258e
- Copia obtenida el 23 de noviembre de 2026 mediante GitHub, archivo por archivo, en Base64 para preservar sus bytes.
- Contiene los 39 archivos del árbol de ese commit, incluidas configuraciones, RTL, documentación y pruebas originales. Es una instantánea, sin historial Git propio.
- Todos los archivos se cotejaron con los identificadores de blobs Git del árbol remoto. `MANIFIESTO.json` registra tamaños, hashes y modos originales.

La suite de verificación existente en `VLSI/femto_UN/test/README.md` identifica este commit como RTL del silicio. Esta referencia conserva exactamente esa versión; la correspondencia con la revisión física concreta debe contrastarse con el identificador del tapeout. No se afirma que sea el primer commit histórico ni la versión actual de la rama remota.

## Organización

```text
chip_original_femto_UN/
├── REFERENCIA.md             ← identificación de la base
├── MANIFIESTO.json           ← hashes de los archivos originales
├── verificar_original.py     ← comprobación de integridad, solo lectura
├── original/                ← COPIA ORIGINAL: NO MODIFICAR
│   ├── src/                 ← CPU, controladores y sistema originales
│   ├── test/                ← pruebas que existían en ese commit
│   ├── docs/
│   ├── info.yaml            ← top y fuentes del diseño Tiny Tapeout
│   └── ...
└── pruebas_externas/         ← trabajo nuevo, fuera de la referencia
```

## Regla de trabajo

`original/` conserva sus errores y su contenido original. Sus archivos y directorios están en solo lectura para evitar cambios accidentales; no es un bloqueo irreversible.

No editar, aplicar parches ni ejecutar compilaciones que escriban dentro de `original/`. Los bancos de prueba nuevos, firmware compensado, scripts Python, registros, VCD y resultados se guardarán en `pruebas_externas/`. Las herramientas leerán el RTL de `original/src/` mediante rutas explícitas y usarán como directorio de trabajo una carpeta externa.

En particular, cualquier compensación debe hacerse fuera del hardware original: preparación de la imagen de Flash, ajuste del reloj externo, modelos/emuladores de memoria o firmware de los dispositivos externos. Una simulación favorable no se presentará como medición del chip físico.

Para comprobar que la referencia permanece intacta, desde esta carpeta:

```sh
python3 verificar_original.py
```

No cambia archivos. Comprueba los 39 archivos, sus hashes, ausencia de archivos adicionales y permisos de solo lectura.

Las carpetas `VLSI/femtoRV`, `VLSI-prueba-cpu` y `VLSI-fpga-memoria` son otros trabajos. No son la referencia de este estudio del chip original.

NOTA DE EXPORTACION GIT: Git no conserva permisos de solo lectura. La verificación predeterminada coteja contenido y archivos; --solo-lectura añade la comprobación estricta de permisos. El RTL de original/ no se ha modificado.
