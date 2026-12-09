#!/usr/bin/env python3
"""Regression matching Pico synchronization and repeated human operations."""
from pathlib import Path
import subprocess
v=Path(__file__).resolve().parents[1]
b=v.parent/'build/femto_23k256_v5/repeated_operations';b.mkdir(parents=True,exist_ok=True)
subprocess.run(['python3',str(v/'scripts/build_firmware.py'),'--output',str(b)],check=True)
blocks=(b/'image_blocks.txt').read_text().strip()
sources=sorted((v/'rtl').glob('*.v'))+sorted((v/'rtl/shared').glob('*.v'))+[v/'sim/flash_model.v',v/'sim/sram23k256_model.v',v/'sim/repeated_operations_tb.v']
subprocess.run(['iverilog','-g2012','-DSIM_CLOCK_22M5','-s','repeated_operations_tb',f'-Prepeated_operations_tb.BLOCKS={blocks}','-o',str(b/'test.vvp'),*map(str,sources)],check=True)
with (b/'test.log').open('w')as f:
 result=subprocess.run(['vvp',str(b/'test.vvp')],cwd=b,stdout=f,stderr=subprocess.STDOUT,timeout=1200)
text=(b/'test.log').read_text()
if result.returncode or 'PASS: calculator' not in text:raise RuntimeError(text)
print(text)
