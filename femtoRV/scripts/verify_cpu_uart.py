#!/usr/bin/env python3
"""Compila el firmware actual y verifica TXD usando Icarus, sin tocar artefactos.

Puede usarse --cpu /ruta/cpu.v para comparar otra implementación.
La base temporal UART refleja el RTL actual: no valida el baud nominal 115200.
"""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--cpu', type=Path, default=ROOT/'OpenLane/src/femtorv32_quark_un_irq.v')
parser.add_argument('--iverilog', default='iverilog', help='Compilador; por defecto usa PATH')
parser.add_argument('--vvp', default='vvp', help='Ejecutor; por defecto usa PATH')
args = parser.parse_args()
cpu = args.cpu.resolve()
sources = ['femto_TB.v', 'OpenLane/src/femto.v',
           'OpenLane/src/perip_uart.v', 'OpenLane/src/uart.v',
           'OpenLane/src/MappedSPIFlash.v', 'OpenLane/src/MappedSPIRAM.v',
           'cores/sim_spi_flash/spiflash.v', 'cores/sim_spi_ram/spiram.v']
monitor = r'''
`timescale 1ns/1ps
module review_top;
  femto_TB tb();
  integer bytes=0, k;
  reg [7:0] b;
  // 40 ns de reloj. El contador actual recarga divisor-2: 208 ciclos/bit.
  localparam BIT_NS = 40 * 16 * ((27000000 / 115200 / 16) - 1);
  always @(negedge tb.CLK) begin
    if(tb.RESET && tb.uut.CPU.state == 4'b0100) begin
      if(tb.uut.CPU.instr[19:15] === 5'd0 && tb.uut.CPU.rs1 !== 32'd0)
        $fatal(1, "Lectura rs1 de x0 incorrecta");
      if(tb.uut.CPU.instr[24:20] === 5'd0 && tb.uut.CPU.rs2 !== 32'd0)
        $fatal(1, "Lectura rs2 de x0 incorrecta");
    end
  end
  initial forever begin
    @(negedge tb.TXD);
    if(tb.RESET) begin
      #(BIT_NS/2);
      if(tb.TXD !== 1'b0) $fatal(1, "Bit de inicio incorrecto");
      for(k=0;k<8;k=k+1) begin
        #BIT_NS; b[k]=tb.TXD;
      end
      #BIT_NS;
      if(tb.TXD !== 1'b1) $fatal(1, "Bit de parada incorrecto");
      bytes=bytes+1;
      $display("UART_BYTE %0d %02x",bytes,b);
    end
  end
  final $display("UART_TOTAL %0d", bytes);
endmodule
'''

with tempfile.TemporaryDirectory(prefix='femto-cpu-uart-') as tmp:
    work = Path(tmp)
    def run(command):
        result = subprocess.run([str(x) for x in command], cwd=work,
                                capture_output=True, text=True, timeout=120)
        if result.returncode:
            raise SystemExit(result.stdout + result.stderr)
        return result.stdout
    for name, arch in [('uart_full_demo', 'rv32i_zicsr'), ('putchar', 'rv32i')]:
        run(['riscv64-unknown-elf-as', '-march='+arch, '-mabi=ilp32',
             ROOT/'firmware/asm'/f'{name}.S', '-o', work/f'{name}.o'])
    run(['riscv64-unknown-elf-ld', '-m', 'elf32lriscv', '-T',
         ROOT/'firmware/asm/bram.ld', '-o', work/'demo.elf',
         work/'uart_full_demo.o', work/'putchar.o'])
    run(['riscv64-unknown-elf-objcopy', '-O', 'verilog', work/'demo.elf', work/'demo.hex'])
    (work/'monitor.v').write_text(monitor)
    run([args.iverilog, '-g2012', '-s', 'review_top', '-DBENCH', '-DSIM',
         '-o', work/'sim.vvp', work/'monitor.v', cpu, *[ROOT/p for p in sources]])
    log = run([args.vvp, work/'sim.vvp', '+firmware='+str(work/'demo.hex')])
    values = re.findall(r'UART_BYTE (\d+) ([0-9a-fA-F]{2})', log)
    expected = b'Hello World\nOp\nR=\nHello World\n'
    actual = bytes(int(value,16) for _, value in values)
    if actual != expected:
        raise SystemExit(f'FAIL: esperado {expected!r}; obtenido {actual!r}\n{log}')
    print('CPU:', cpu)
    print('PASS: 30 bytes correctos en TXD, inicio/parada válidos y lecturas de x0 correctas.')
    print('TXD:', repr(actual))
    print('Alcance: demo UART; no valida toda RV32I, interrupciones ni baud nominal.')
