#!/usr/bin/env python3
import argparse,hashlib,json,subprocess
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('--output',type=Path,required=True)
p.add_argument('--repeat-cycles',type=int)
a=p.parse_args()
v=Path(__file__).resolve().parents[1]
b=a.output.resolve();b.mkdir(parents=True,exist_ok=True)
defines=[] if a.repeat_cycles is None else ['--defsym',f'UART_REPEAT_CYCLES={a.repeat_cycles}']
subprocess.run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',*defines,str(v/'firmware/calculator_uart_irq.S'),'-o',str(b/'program.o')],check=True)
subprocess.run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-T',str(v/'firmware/bram.ld'),'-o',str(b/'program.elf'),str(b/'program.o')],check=True)
subprocess.run(['riscv64-unknown-elf-objcopy','-O','binary',str(b/'program.elf'),str(b/'program.bin')],check=True)
(b/'program.lst').write_text(subprocess.check_output(['riscv64-unknown-elf-objdump','-d',str(b/'program.elf')],text=True))
data=(b/'program.bin').read_bytes()
if not 0<len(data)<=4096:raise SystemExit('Firmware must fit the first 4 KiB sector')
blocks=(len(data)+15)//16
padded=data+b'\xff'*(blocks*16-len(data))
(b/'firmware_blocks.hex').write_text(''.join(padded[i:i+16].hex()+'\n' for i in range(0,len(padded),16)))
(b/'image_blocks.txt').write_text(str(blocks)+'\n')
(b/'firmware.json').write_text(json.dumps(dict(bytes=len(data),blocks=blocks,flash_address='000000',stack_pointer='00018000',sha256=hashlib.sha256(data).hexdigest(),application="UART calculator RX/TX IRQ",protocol="ASCII expression + LF; echo per byte"),indent=2)+'\n')
print(f'Firmware: {len(data)} bytes, {blocks} blocks, SP=00018000, Flash address=0')
