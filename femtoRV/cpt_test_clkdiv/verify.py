#!/usr/bin/env python3
"""Verifica los tres bloques y ensambla uart_full_demo.S + putchar.S originales."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

HERE=Path(__file__).resolve().parent
ROOT=HERE.parent
sys.path.insert(0,str(ROOT/'scripts'))
from verify_cpu_study import build

SOURCES=[HERE/name for name in ('cpt_test_clkdiv.v','clock_divider.v','cpu_memories.v','display.v')]
SOURCES += [ROOT/'OpenLane/src/femtorv32_quark_un_irq.v']


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--firmware-only',action='store_true')
    parser.add_argument('--normal-only',action='store_true')
    parser.add_argument('--iverilog',default='iverilog')
    parser.add_argument('--vvp',default='vvp')
    parser.add_argument('--output',type=Path,default=ROOT/'build/cpt_test_clkdiv')
    args=parser.parse_args();work=args.output.resolve();run=build(work)
    if args.firmware_only:return
    for divisor in ((1,) if args.normal_only else (1,4)):
        binary=work/f'cpt_{divisor}.vvp'
        run([args.iverilog,'-g2012','-s','cpt_tb',f'-Pcpt_tb.HALF_DIV={divisor}',
             '-o',binary,*SOURCES,HERE/'sim/cpt_tb.v'])
        log=run([args.vvp,binary,*(['+waves'] if divisor==1 else [])])
        (work/f'cpt_{divisor}.log').write_text(log)
        data=bytes(int(x,16) for x in re.findall(r'CHAR \d+ ([0-9a-f]{2})',log))
        if data!=b'Hello World\nOp\nR=\n'*2 or 'PASS:' not in log:raise RuntimeError(log)
        print('\n'.join(l for l in log.splitlines() if l.startswith('PASS:')),flush=True)
    if not args.normal_only:
        run([args.iverilog,'-g2012','-s','clock_8hz_tb','-o',work/'clock.vvp',
             HERE/'clock_divider.v',HERE/'sim/clock_8hz_tb.v'])
        log=run([args.vvp,work/'clock.vvp'])
        (work/'clock_8hz.log').write_text(log)
        if 'PASS:' not in log:raise RuntimeError(log)
        print('\n'.join(l for l in log.splitlines() if l.startswith('PASS:')),flush=True)


if __name__=='__main__':main()
