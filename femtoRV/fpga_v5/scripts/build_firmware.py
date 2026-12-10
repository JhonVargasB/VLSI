#!/usr/bin/env python3
import argparse,hashlib,json,subprocess
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('--output',type=Path,required=True)
p.add_argument('--repeat-cycles',type=int)
p.add_argument('--source',choices=['calculator','ram_test'],default='calculator')
p.add_argument('--ram-test-words',type=int,default=8192)
a=p.parse_args()
v=Path(__file__).resolve().parents[1]
b=a.output.resolve();b.mkdir(parents=True,exist_ok=True)
defines=[] if a.repeat_cycles is None else ['--defsym',f'UART_REPEAT_CYCLES={a.repeat_cycles}']
if a.source=='ram_test':
 if not 1<=a.ram_test_words<=8192:raise SystemExit('RAM test words must be 1..8192')
 defines+=['--defsym',f'RAM_TEST_WORDS={a.ram_test_words}']
subprocess.run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',*defines,str(v/'firmware'/('ram_test.S' if a.source=='ram_test' else 'calculator_uart_irq.S')),'-o',str(b/'program.o')],check=True)
subprocess.run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-T',str(v/'firmware/bram.ld'),'-o',str(b/'program.elf'),str(b/'program.o')],check=True)
subprocess.run(['riscv64-unknown-elf-objcopy','-O','binary',str(b/'program.elf'),str(b/'program.bin')],check=True)
(b/'program.lst').write_text(subprocess.check_output(['riscv64-unknown-elf-objdump','-d',str(b/'program.elf')],text=True))
data=(b/'program.bin').read_bytes()
if not 0<len(data)<=4096:raise SystemExit('Firmware must fit the first 4 KiB sector')
blocks=(len(data)+15)//16
padded=data+b'\xff'*(blocks*16-len(data))
(b/'firmware_blocks.hex').write_text(''.join(padded[i:i+16].hex()+'\n' for i in range(0,len(padded),16)))
(b/'image_blocks.txt').write_text(str(blocks)+'\n')
(b/'firmware.json').write_text(json.dumps(dict(bytes=len(data),blocks=blocks,flash_address='000000',stack_pointer='00010040',sha256=hashlib.sha256(data).hexdigest(),application="UART calculator RX/TX IRQ",protocol="ASCII expression + LF; echo per byte"),indent=2)+'\n')
print(f'Firmware: {len(data)} bytes, {blocks} blocks, SP=00010040, Flash address=0')

if a.source=='ram_test':
 info=json.loads((b/'firmware.json').read_text())
 info.update(application='SRAM diagnostic executed by CPU, no stack, no IRQ',stack_pointer='unused',ram_test_words=a.ram_test_words)
 (b/'firmware.json').write_text(json.dumps(info,indent=2)+'\n')
