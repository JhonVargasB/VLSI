#!/usr/bin/env python3
"""Prueba memorias internas y CPU; no programa FPGA ni modifica el sistema SPI."""
from pathlib import Path
import argparse
import re
import subprocess
import tempfile
from bin_to_bram import convert

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT/'fpga/rtl'
SIM = ROOT/'fpga/sim'
FILES = [RTL/name for name in ['ProgramROM.v','DataRAM.v','MappedProgramMemory.v','MappedDataMemory.v']]
SOC_FILES = FILES + [ROOT/'OpenLane/src'/name for name in ['femtorv32_quark_un_irq.v','perip_uart.v','uart.v']] + [SIM/'internal_memory_soc_tb.v']
MESSAGE = b'Hello World - memoria interna\n'


def verify(work, args):
    work.mkdir(parents=True, exist_ok=True)
    def run(command):
        result = subprocess.run([str(s) for s in command], cwd=work,
                                capture_output=True, text=True, timeout=120)
        if result.returncode:
            raise RuntimeError(result.stdout+result.stderr)
        return result.stdout
    def simulate(top, sources, stem, waves=False):
        run([args.iverilog,'-g2012','-s',top,'-o',work/(stem+'.vvp'),*sources])
        log=run([args.vvp,work/(stem+'.vvp'),*(['+waves'] if waves else [])])
        (work/(stem+'.log')).write_text(log)
        return log
    def firmware(name):
        source=ROOT/'firmware/asm'/name
        run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',source,'-o',work/'program.o'])
        run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-T',ROOT/'firmware/asm/bram.ld','-o',work/'program.elf',work/'program.o'])
        run(['riscv64-unknown-elf-objcopy','-O','binary',work/'program.elf',work/'program.bin'])
        count=convert(work/'program.bin',work/'program_words.hex')
        (work/'program.lst').write_text(run(['riscv64-unknown-elf-objdump','-d','-M','no-aliases',work/'program.elf']))
        print(f'Firmware {name}: {count} / 4096 bytes.')
    if not args.demo_only:
        words=[0x11223344,0xAABBCCDD,0x0,0x1,0x89ABCDEF,0x76543210,0xFFFFFFFF,0x55667788]
        (work/'program_test.hex').write_text(''.join(f'{w:08x}\n' for w in words))
        log=simulate('internal_memories_tb',FILES+[SIM/'internal_memories_tb.v'],'unit')
        assert 'PASS:' in log, log
        print(log.strip())
        firmware('memory_access_bram.S')
        log=simulate('internal_memory_isa_tb',SOC_FILES+[SIM/'internal_memory_isa_tb.v'],'isa')
        assert 'PASS: CPU' in log, log
        print(log.strip())
    firmware('hello_world_bram.S')
    log=simulate('internal_memory_soc_tb',SOC_FILES,'uart',args.waves)
    hits=re.findall(r'UART_BYTE (\d+) ([0-9a-fA-F]{2})',log)
    actual=bytes(int(value,16) for _,value in hits)
    if actual!=MESSAGE:
        raise RuntimeError(f'TXD incorrecto: esperado {MESSAGE!r}, recibido {actual!r}\n{log}')
    print('PASS TXD:',repr(actual))
    print('Prueba de memoria interna completada. UART usa su base temporal actual; no valida baud nominal.')
    if args.waves:print('Ondas:',work/'internal_memory.vcd')


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--iverilog',default='iverilog')
    p.add_argument('--vvp',default='vvp')
    p.add_argument('--output',type=Path,help='Conserva firmware, logs y simulaciones en esa carpeta.')
    p.add_argument('--waves',action='store_true')
    p.add_argument('--demo-only',action='store_true')
    a=p.parse_args()
    try:
        if a.output:verify(a.output.resolve(),a)
        else:
            with tempfile.TemporaryDirectory(prefix='femto-internal-memory-') as tmp:
                verify(Path(tmp),a)
    except (RuntimeError,ValueError,subprocess.TimeoutExpired) as error:
        raise SystemExit(str(error))


if __name__=='__main__':main()
