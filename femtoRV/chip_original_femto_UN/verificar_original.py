#!/usr/bin/env python3
"""Comprueba la instantánea original sin modificarla ni escribir cachés."""
import hashlib
import json
from pathlib import Path
import stat
import sys


def main():
    root = Path(__file__).resolve().parent
    original = root / 'original'
    manifest = json.loads((root / 'MANIFIESTO.json').read_text())
    strict = '--solo-lectura' in sys.argv
    errors = []
    expected = {entry['ruta'] for entry in manifest['archivos']}
    actual = {str(p.relative_to(original)) for p in original.rglob('*')
              if p.is_file() or p.is_symlink()}
    for name in sorted(actual - expected):
        errors.append(f'Archivo adicional: {name}')
    for entry in manifest['archivos']:
        path = original / entry['ruta']
        if path.is_symlink() or not path.is_file():
            errors.append(f'Archivo ausente o sustituido: {entry["ruta"]}')
            continue
        data = path.read_bytes()
        blob = hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()
        if (len(data) != entry['bytes'] or blob != entry['git_blob_sha1']
                or hashlib.sha256(data).hexdigest() != entry['sha256']):
            errors.append(f'Contenido modificado: {entry["ruta"]}')
        if strict and stat.S_IMODE(path.stat().st_mode) & 0o222:
            errors.append(f'Archivo con permiso de escritura: {entry["ruta"]}')
    for path in [original, *(p for p in original.rglob('*') if p.is_dir())]:
        if path.is_symlink() or (strict and stat.S_IMODE(path.stat().st_mode) & 0o222):
            errors.append(f'Directorio no protegido: {path.relative_to(root)}')
    if errors:
        print('\n'.join(errors), file=sys.stderr)
        return 1
    print(f'OK: {len(expected)} archivos originales intactos (permisos estrictos opcionales con --solo-lectura).')
    print(f'Base: {manifest["repositorio"]} @ {manifest["commit"]}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
