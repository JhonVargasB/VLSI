"""Banco aislado y UART polling/IRQ: mismos operandos, memoria ideal y reloj."""
from pathlib import Path
import subprocess,json,re,sys
r=Path(__file__).resolve().parents[1];results={};py=sys.executable
for variant in ['base','v3','v4','v5']:
 v=r/'femtoRV'/('fpga_'+variant)
 subprocess.run([py,v/'scripts/run_units.py'],check=True)
 results[variant]={}
 for mode in [0,1]:
  b=r/'build/benchmark'/variant/('irq' if mode else 'polling');b.mkdir(parents=True,exist_ok=True)
  def run(args,**kw):return subprocess.run(list(map(str,args)),check=True,**kw)
  run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32','--defsym',f'IRQ_MODE={mode}',r/'tests/uart_concurrencia/program.S','-o',b/'program.o'])
  run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-Ttext=0','-o',b/'program.elf',b/'program.o'])
  run(['riscv64-unknown-elf-objcopy','-O','verilog',b/'program.elf',b/'program.hex'])
  syms={line.split()[2]:int(line.split()[0],16)for line in subprocess.check_output(['riscv64-unknown-elf-nm',b/'program.elf'],text=True).splitlines()if len(line.split())==3}
  params={'START':'bench_start','FINISH':'bench_finish','WAIT_START':'wait_start','WAIT_END':'wait_end','WORK_START':'work_start','WORK_END':'work_end','ISR':'isr','BODY':'isr_body','EXIT':'isr_exit'}
  rtl=[v/'rtl/femtorv32_quark_un_irq.v',v/'rtl/peripheral_uart_rx_tx_irq.v',v/'rtl/shared/uart.v']
  if variant!='base':rtl +=[v/'rtl/RegisterFiles.v',v/'rtl/M9KMacros.v']
  run(['iverilog','-g2012','-s','bench_tb',f'-Pbench_tb.IRQ_MODE={mode}',*[f'-Pbench_tb.{p}={syms[s]}'for p,s in params.items()],'-o',b/'bench.vvp',*rtl,r/'tests/uart_concurrencia/bench_tb.v'])
  out=subprocess.check_output(['vvp',str(b/'bench.vvp'),'+waves'],cwd=b,text=True)
  (b/'test.log').write_text(out);print(variant,out.strip(),flush=True)
  if 'PASS:'not in out:raise SystemExit('Benchmark sin PASS')
  values={k:int(x)for k,x in re.findall(r'(\w+)=(\d+)',next(l for l in out.splitlines()if l.startswith('METRICS:')))}
  results[variant]['irq' if mode else 'polling']=values
for variant,modes in results.items():
 if modes['polling']['busy_cycles']!=modes['irq']['busy_cycles'] or modes['polling']['wire_cycles']!=modes['irq']['wire_cycles']:
  raise SystemExit('FAIL: distinta fase o duración UART en '+variant)
b=r/'build/benchmark';(b/'uart.json').write_text(json.dumps(results,indent=2)+'\n')
print('PASS: benchmarks de cuatro arquitecturas, dos modos UART')
