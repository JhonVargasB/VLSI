#!/usr/bin/env python3
"""Prepara únicamente la memoria externa; no altera el RTL original."""
import argparse
from pathlib import Path
import subprocess
import sys

p = argparse.ArgumentParser(description=__doc__)
p.add_argument('binary', type=Path)
p.add_argument('output', type=Path)
p.add_argument('--shift', type=int, choices=(0, 1), default=0)
a = p.parse_args()
data = a.binary.read_bytes()
if len(data) + 8 > 4096:
    p.error('El programa y los bytes de guarda deben caber en 4096 bytes.')
# Los bytes finales también deben codificarse: conservan el último bit leído.
image = data + b'\xff' * (4096 - len(data))
raw = a.output / 'flash_original.bin'
raw.write_bytes(image)
if a.shift:
    subprocess.run([sys.executable, str(Path(__file__).with_name('fix_shift.py')),
                    str(raw), str(a.output / 'flash_compensada.bin'),
                    '--bits', '1', '--dir', 'right'], check=True)
    image = (a.output / 'flash_compensada.bin').read_bytes()
(a.output / 'programa.hex').write_text('@00000000\n' + '\n'.join(
    ' '.join(f'{b:02X}' for b in image[i:i+16])
    for i in range(0, len(image), 16)) + '\n')
print(f'Imagen externa: {len(data)} bytes de firmware; compensación Python={a.shift}.')
