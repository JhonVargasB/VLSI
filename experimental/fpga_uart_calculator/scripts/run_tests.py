#!/usr/bin/env python3
import argparse
from pathlib import Path
import subprocess

p=argparse.ArgumentParser()
p.add_argument('--waves',action='store_true')
p.add_argument('--spi-div',type=int,default=2)
a=p.parse_args()
v=Path(__file__).resolve().parents[1];r=v.parent
b=r/'build/uart_calculator_irq/sim';b.mkdir(parents=True,exist_ok=True)
subprocess.run(['/usr/bin/python3',str(v/'scripts/build_firmware.py'),'--output',str(b)],check=True)
blocks=int((b/'image_blocks.txt').read_text())
rtl=sorted((v/'rtl').glob('*.v'))+sorted((v/'rtl/shared').glob('*.v'))
rtl += [v/'sim/flash_model.v',v/'sim/calculator_tb.v']
subprocess.run(['/usr/bin/iverilog','-g2012','-DSIM_CLOCK_22M5','-s','calculator_tb',
 f'-Pcalculator_tb.BLOCKS={blocks}',f'-Pcalculator_tb.SPI_DIV={a.spi_div}',
 '-o',str(b/'sim.vvp'),*map(str,rtl)],check=True)
with (b/'test.log').open('w') as log:
 result=subprocess.run(['/usr/bin/vvp',str(b/'sim.vvp')]+(['+waves'] if a.waves else []),cwd=b,stdout=log,stderr=subprocess.STDOUT,timeout=240)
text=(b/'test.log').read_text();print(text)
if result.returncode or 'PASS: calculator' not in text:raise SystemExit(1)
