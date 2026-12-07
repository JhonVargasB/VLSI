#!/usr/bin/env python3
"""Valida UART repetida y el primer envio del binario con retardo real."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile
from bin_to_bram import convert
from verify_fpga_top import ROOT, SOURCES


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--iverilog',default='iverilog')
    parser.add_argument('--vvp',default='vvp')
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='femto-repeat-') as temp:
        work=Path(temp)

        def run(command):
            result=subprocess.run([str(x) for x in command],cwd=work,
                                  capture_output=True,text=True,timeout=120)
            if result.returncode:
                raise RuntimeError(result.stdout+result.stderr)
            return result.stdout

        for fast in (True,False):
            definitions=['--defsym','UART_REPEAT_DELAY=8'] if fast else []
            run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',
                 *definitions,ROOT/'firmware/asm/uart_repeat_bram.S','-o','program.o'])
            run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-T',
                 ROOT/'firmware/asm/bram.ld','-o','program.elf','program.o'])
            run(['riscv64-unknown-elf-objcopy','-O','binary','program.elf','program.bin'])
            convert(work/'program.bin',work/'program_words.hex')
            params=['-Puart_repeat_tb.FRAMES=1','-Puart_repeat_tb.CHECK_LONG_DELAY=1'] if not fast else []
            run([args.iverilog,'-g2012','-s','uart_repeat_tb',*params,'-o','repeat.vvp',
                 *SOURCES,ROOT/'fpga/sim/uart_repeat_tb.v'])
            log=run([args.vvp,'repeat.vvp'])
            actual=bytes(int(value,16) for value in re.findall(r'UART_BYTE \d+ ([0-9a-f]{2})',log))
            expected=b'Hello World - memoria interna\n'*(2 if fast else 1)
            if actual != expected or 'PASS:' not in log:
                raise RuntimeError(log)
            print('\n'.join(line for line in log.splitlines() if line.startswith('PASS:')))


if __name__=='__main__':
    main()
