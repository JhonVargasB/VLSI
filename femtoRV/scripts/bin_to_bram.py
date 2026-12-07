#!/usr/bin/env python3
"""Convierte un binario RV32 little-endian a palabras para $readmemh de ROM."""
from pathlib import Path
import argparse


def convert(binary, output, size_bytes=4096):
    if size_bytes <= 0 or size_bytes % 4:
        raise ValueError('El tamaño de ROM debe ser positivo y múltiplo de cuatro.')
    data = Path(binary).read_bytes()
    if len(data) > size_bytes:
        raise ValueError(f'Firmware de {len(data)} bytes no cabe en ROM de {size_bytes}.')
    image = bytearray(b'\x13\x00\x00\x00' * (size_bytes // 4))
    image[:len(data)] = data
    # Byte de dirección menor = byte menos significativo de la palabra RV32.
    words = [int.from_bytes(image[i:i+4], 'little') for i in range(0,size_bytes,4)]
    Path(output).write_text(''.join(f'{word:08x}\n' for word in words))
    return len(data)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('binary', type=Path)
    p.add_argument('output', type=Path)
    p.add_argument('--size-bytes', type=int, default=4096)
    a = p.parse_args()
    try:
        count = convert(a.binary, a.output, a.size_bytes)
    except ValueError as error:
        p.error(str(error))
    print(f'{count} bytes de firmware; {a.size_bytes//4} palabras de ROM escritas.')
