# Referencia fija del chip y pruebas externas

Los 39 archivos de `femtoRV/chip_original_femto_UN/original` coinciden byte a byte con el commit de origen. No se aplican parches al hardware.

```bash
cd femtoRV/chip_original_femto_UN
python3 verificar_original.py
cd pruebas_externas
make comprobar_script
make sim_only
make sim_only SHIFT=1
make wave
```

El script de verificación externo se adaptó únicamente para reconocer que Git no conserva permisos de solo lectura. Con `--solo-lectura` puede comprobarlos explícitamente en una copia protegida. Los hashes y el RTL original permanecen iguales.

El modelo externo representa el protocolo SPI modo 0, no todos los tiempos de un chip físico. Las simulaciones del sistema pueden terminar con datos incorrectos: eso no es un PASS funcional. Consultar el README de pruebas y docs/VALIDACION.md.
