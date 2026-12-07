#!/usr/bin/env python3
"""Prueba el top de placa con reloj de 50 MHz y recepción UART nominal."""
import argparse
from pathlib import Path
import re
import subprocess
from bin_to_bram import convert

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / 'fpga/rtl'
SOURCES = [RTL / name for name in (
    'ClockDivider.v', 'ResetSynchronizer.v', 'SevenSegmentDisplay.v', 'UartActivityLED.v',
    'fpga_top.v', 'femto.v', 'ProgramROM.v', 'DataRAM.v',
    'MappedProgramMemory.v', 'MappedDataMemory.v')]
SOURCES += [ROOT / 'OpenLane/src' / name for name in (
    'femtorv32_quark_un_irq.v', 'perip_uart.v', 'uart.v')]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--iverilog', default='iverilog')
    parser.add_argument('--vvp', default='vvp')
    parser.add_argument('--waves', action='store_true')
    args = parser.parse_args()
    work = args.output.resolve()

    def run(command):
        result = subprocess.run([str(x) for x in command], cwd=work,
                                capture_output=True, text=True, timeout=120)
        if result.returncode:
            raise RuntimeError(result.stdout + result.stderr)
        return result.stdout

    symbols = run(['riscv64-unknown-elf-nm', work/'program.elf'])
    halt = re.search(r'^([0-9a-f]+)\s+[tT]\s+halt$', symbols, re.M)
    if not halt:
        raise RuntimeError('No se encuentra halt; generar hello_world_bram.S primero.')
    for top, div in [('fpga_support_tb', None), ('fpga_top_tb', 1), ('fpga_top_tb', 3)]:
        stem = top + (f'_{div}' if div else '')
        output = work / (stem+'.vvp')
        params = [f'-Pfpga_top_tb.HALF_DIV={div}'] if div else []
        run([args.iverilog, '-g2012', '-s', top, *params, '-o', output,
             *SOURCES, ROOT/'fpga/sim'/f'{top}.v'])
        log = run([args.vvp, output, f'+halt_pc={halt[1]}',
                   *(['+waves'] if args.waves and div == 1 else [])])
        (work/(stem+'.log')).write_text(log)
        if div:
            data = bytes(int(v, 16) for v in re.findall(r'UART_BYTE \d+ ([0-9a-f]{2})', log))
            if data != b'Hello World - memoria interna\n':
                raise RuntimeError(f'UART incorrecta: {data!r}\n{log}')
        if 'PASS:' not in log:
            raise RuntimeError(log)
        print('\n'.join(line for line in log.splitlines() if line.startswith('PASS:')))
    print('PASS: top de placa; UART 115200 baud con DIV=1 y ralentizacion proporcional con DIV=3.')

    # El ejemplo lento usa otra ROM y otro directorio; no sustituye al Hello World.
    debug = work/'debug_demo'
    debug.mkdir(exist_ok=True)
    run(['riscv64-unknown-elf-as', '-march=rv32i', '-mabi=ilp32',
         ROOT/'firmware/asm/debug_display_bram.S', '-o', debug/'program.o'])
    run(['riscv64-unknown-elf-ld', '-m', 'elf32lriscv', '-T', ROOT/'firmware/asm/bram.ld',
         '-o', debug/'program.elf', debug/'program.o'])
    run(['riscv64-unknown-elf-objcopy', '-O', 'binary', debug/'program.elf', debug/'program.bin'])
    convert(debug/'program.bin', debug/'program_words.hex')
    run([args.iverilog, '-g2012', '-s', 'fpga_debug_tb', '-o', debug/'debug.vvp',
         *SOURCES, ROOT/'fpga/sim/fpga_debug_tb.v'])
    result = subprocess.run([args.vvp, str(debug/'debug.vvp')], cwd=debug,
                            capture_output=True, text=True, timeout=120)
    (debug/'debug.log').write_text(result.stdout+result.stderr)
    if result.returncode or 'PASS:' not in result.stdout:
        raise RuntimeError(result.stdout+result.stderr)
    print('\n'.join(line for line in result.stdout.splitlines() if line.startswith('PASS:')))


if __name__ == '__main__':
    main()
