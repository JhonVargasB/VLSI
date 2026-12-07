#!/usr/bin/env python3
"""Ensambla los originales uart_full_demo.S y putchar.S; prueba el top de estudio."""
import argparse
from pathlib import Path
import re
import subprocess
from bin_to_bram import convert

ROOT=Path(__file__).resolve().parents[1]
FILES=[ROOT/'fpga/rtl'/name for name in ('ClockDivider.v','ResetSynchronizer.v',
       'SevenSegmentDisplay.v','ProgramROM.v','DataRAM.v','MappedDataMemory.v')]
FILES += [ROOT/'fpga/rtl/cpu_debug'/name for name in ('PacedProgramMemory.v','CpuStudySoC.v','cpu_debug_top.v')]
FILES += [ROOT/'OpenLane/src/femtorv32_quark_un_irq.v']


def build(work):
    work.mkdir(parents=True,exist_ok=True)
    def run(command):
        result=subprocess.run([str(x) for x in command],cwd=work,capture_output=True,text=True,timeout=120)
        if result.returncode:raise RuntimeError(result.stdout+result.stderr)
        return result.stdout
    for name in ('uart_full_demo','putchar'):
        run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',
             ROOT/'firmware/asm'/f'{name}.S','-o',f'{name}.o'])
    run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-T',ROOT/'firmware/asm/bram.ld',
         '-o','program.elf','uart_full_demo.o','putchar.o'])
    run(['riscv64-unknown-elf-objcopy','-O','binary','program.elf','program.bin'])
    size=convert(work/'program.bin',work/'program_words.hex')
    (work/'program.lst').write_text(run(['riscv64-unknown-elf-objdump','-d','-M','no-aliases','program.elf']))
    print('Firmware original enlazado:',size,'/ 4096 bytes.')
    return run


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,default=ROOT/'build/cpu_debug')
    parser.add_argument('--firmware-only',action='store_true')
    parser.add_argument('--normal-only',action='store_true',help='Sin pausa artificial entre instrucciones.')
    parser.add_argument('--iverilog',default='iverilog')
    parser.add_argument('--vvp',default='vvp')
    args=parser.parse_args();work=args.output.resolve();run=build(work)
    if args.firmware_only:return
    for interval in ((1,) if args.normal_only else (1,64,97)):
        binary=work/f'study_{interval}.vvp'
        run([args.iverilog,'-g2012','-s','cpu_debug_tb',f'-Pcpu_debug_tb.STEP_CYCLES={interval}',
             '-o',binary,*FILES,ROOT/'fpga/sim/cpu_debug_tb.v'])
        log=run([args.vvp,binary,*(['+waves'] if interval==1 else [])])
        (work/f'study_{interval}.log').write_text(log)
        data=bytes(int(x,16) for x in re.findall(r'CHAR \d+ ([0-9a-f]{2})',log))
        if data != b'Hello World\nOp\nR=\n'*2 or 'PASS:' not in log:raise RuntimeError(log)
        print('\n'.join(l for l in log.splitlines() if l.startswith('PASS:')))


if __name__=='__main__':main()
