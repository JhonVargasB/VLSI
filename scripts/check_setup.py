"""Comprueba herramientas sin instalar ni modificar el entorno."""
import os,shutil,sys
from pathlib import Path
required=['python3','make','iverilog','vvp','riscv64-unknown-elf-as','riscv64-unknown-elf-ld','riscv64-unknown-elf-nm','riscv64-unknown-elf-objcopy','riscv64-unknown-elf-objdump']
missing=[]
for name in required:
 path=shutil.which(name);print(f'{name}: {path or "FALTA"}')
 if not path:missing.append(name)
for name in ['gtkwave','fst2vcd','yosys']:
 print(f'{name} (opcional para ondas/lint): {shutil.which(name) or "no instalado"}')
q=Path(os.environ.get('QUARTUS_ROOT','/opt/intelFPGA_lite/quartus'))
print(f'Quartus (sólo compilación FPGA): {q}, disponible={(q/"bin/quartus_sh").is_file()}')
print('Debian/Ubuntu: sudo apt install make python3 iverilog gtkwave binutils-riscv64-unknown-elf yosys')
print('Quartus Prime Lite con soporte Cyclone IV se instala por separado; exporta QUARTUS_ROOT.')
if missing:sys.exit('Faltan dependencias obligatorias: '+', '.join(missing))
