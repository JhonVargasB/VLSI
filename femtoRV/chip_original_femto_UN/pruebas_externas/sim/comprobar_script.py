#!/usr/bin/env python3
"""Compara la imagen antes/después del script contra la memoria SPI modo 0."""
import argparse
from pathlib import Path
import subprocess
import sys

p = argparse.ArgumentParser(description=__doc__)
p.add_argument('build', type=Path)
p.add_argument('--iverilog', default='/usr/bin/iverilog')
p.add_argument('--vvp', default='/usr/bin/vvp')
a = p.parse_args()
root = Path(__file__).resolve().parents[1]
build = a.build.resolve()
work = build / 'comprobar_script'
work.mkdir(exist_ok=True)
image = (build / 'flash_original.bin').read_bytes()
size = len((build / 'programa.bin').read_bytes())
words = (size + 3) // 4
(work / 'expected_words.hex').write_text(''.join(
    f'{int.from_bytes(image[i:i+4], "little"):08x}\n' for i in range(0, len(image), 4)))
encoded = work / 'compensada.bin'
subprocess.run([sys.executable, str(root / 'sim/fix_shift.py'),
                str(build / 'flash_original.bin'), str(encoded),
                '--bits', '1', '--dir', 'right'], check=True)
for name, data in [('original', image), ('compensada', encoded.read_bytes())]:
    (work / f'{name}.hex').write_text('@00000000\n' + ' '.join(f'{b:02x}' for b in data) + '\n')
output = work / 'prueba.vvp'
subprocess.run([a.iverilog, '-g2012', '-s', 'flash_script_tb',
                f'-Pflash_script_tb.WORDS={words}', '-o', str(output),
                str(root / 'sim/flash_script_tb.v'), str(root / 'sim/SpiMemory.v'),
                str(root.parent / 'original/src/MappedSPIFlash.v')], check=True)
for flag, name in [(0, 'original'), (1, 'compensada')]:
    result = subprocess.run([a.vvp, str(output), f'+firmware={name}.hex', f'+encoded={flag}'],
                            cwd=work, capture_output=True, text=True)
    (work / f'{name}.log').write_text(result.stdout + result.stderr)
    if result.returncode:
        raise SystemExit(result.stdout + result.stderr)
    print('\n'.join(line for line in result.stdout.splitlines()
                    if line.startswith(('RESULTADO', 'OK:'))))
print(f'Comprobadas {words} palabras de la imagen en las tres fases, antes y después de Python.')
