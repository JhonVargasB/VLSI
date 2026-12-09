#!/usr/bin/env python3
import argparse,subprocess
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('--target',choices=['all','probe','unit','system'],default='all')
p.add_argument('--waves',action='store_true')
a=p.parse_args();v=Path(__file__).resolve().parents[1];root=v.parent
rtl=sorted((v/'rtl').glob('*.v'))+sorted((v/'rtl/shared').glob('*.v'))
def run_case(name,top,parameters,sources,folder,required='PASS:'):
 folder.mkdir(parents=True,exist_ok=True)
 binary=folder/(name+'.vvp')
 command=['iverilog','-g2012','-DSIM_CLOCK_22M5','-s',top]
 command += [f'-P{top}.{k}={value}'for k,value in parameters.items()]
 subprocess.run(command+['-o',str(binary),*map(str,sources)],check=True)
 log=folder/(name+'.log')
 with log.open('w')as f:
  result=subprocess.run(['vvp',str(binary)]+(['-fst','+waves']if a.waves else []),cwd=folder,stdout=f,stderr=subprocess.STDOUT,timeout=1800)
 text=log.read_text()
 if result.returncode or required not in text:raise RuntimeError(text)
 print('\n'.join(line for line in text.splitlines()if line.startswith(('PASS:','CASE PASS:'))),flush=True)
if a.target in ['all','unit']:
 sources=[v/'rtl/UnifiedSPI23K256.v',v/'sim/sram23k256_model.v',v/'sim/flash_read_model.v',v/'sim/controller_tb.v']
 for divider in [1,2,3]:run_case('controller_div'+str(divider),'controller_tb',{'DIV':divider},sources,root/'build/femto_23k256_v3/unit')
if a.target in ['all','probe']:
 sources=[v/'rtl/SRAM23K256SPI.v',v/'rtl/SRAM23K256Reporter.v',v/'rtl/SRAM23K256Probe.v',v/'rtl/shared/uart.v',v/'sim/sram23k256_model.v',v/'sim/probe_tb.v']
 for fault in range(6):
  run_case('probe_fault'+str(fault),'probe_tb',{'FAULT':fault,'WORDS':8192 if fault in [0,4]else 16},sources,root/'build/sram23k256_probe/sim')
if a.target in ['all','system']:
 b=root/'build/femto_23k256_v3/sim';b.mkdir(parents=True,exist_ok=True)
 subprocess.run(['python3',str(v/'scripts/build_firmware.py'),'--output',str(b)],check=True)
 blocks=int((b/'image_blocks.txt').read_text())
 sources=rtl+[v/'sim/flash_model.v',v/'sim/sram23k256_model.v',v/'sim/calculator_tb.v']
 run_case('calculator','calculator_tb',{'BLOCKS':blocks,'SPI_DIV':2},sources,b,required='PASS: calculator')
