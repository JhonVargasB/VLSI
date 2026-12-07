#!/usr/bin/env python3
"""Comprueba que cada señal de la vista GTKWave existe en el VCD."""
from pathlib import Path
import re
import sys

scopes = []
signals = set()
with Path(sys.argv[1]).open() as stream:
    for line in stream:
        fields = line.split()
        if not fields:
            continue
        if fields[0] == '$scope':
            scopes.append(fields[2])
        elif fields[0] == '$upscope':
            scopes.pop()
        elif fields[0] == '$var':
            name = '.'.join(scopes + [fields[4]])
            if len(fields) > 6 and fields[5].startswith('['):
                name += fields[5]
            signals.add(name)
        elif fields[0] == '$enddefinitions':
            break
missing = []
count = 0
for line in Path(sys.argv[2]).read_text().splitlines():
    match = re.search(r'(femto_TB\.[^\s]+)$', line)
    if match and not line.startswith('['):
        count += 1
        if match[1] not in signals:
            missing.append(match[1])
if missing:
    raise SystemExit('Señales ausentes de GTKWave:\n' + '\n'.join(missing))
print(f'OK: {count} señales de GTKWave presentes en el VCD.')
