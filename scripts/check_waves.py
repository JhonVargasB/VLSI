"""Comprueba nombres GTKWave contra las cabeceras VCD/FST generadas."""
from pathlib import Path
import argparse,subprocess,re,json
r=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--variant',choices=['base','v3','v4','v5'],default='base');p.add_argument('--all',action='store_true');a=p.parse_args()
def names_in(path):
 if not path.is_file():raise SystemExit('Falta captura: '+str(path))
 proc=None
 if path.suffix=='.fst':
  proc=subprocess.Popen(['fst2vcd',str(path)],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True);stream=proc.stdout
 else:stream=path.open()
 scope=[];names=set()
 for line in stream:
  parts=line.split()
  if not parts:continue
  if parts[0]=='$scope':scope.append(parts[2])
  elif parts[0]=='$upscope':scope.pop()
  elif parts[0]=='$var':
   name='.'.join(scope+[parts[4]]);names.add(name)
   if len(parts)>5 and parts[5].startswith('['):names.add(name+parts[5])
  elif parts[0]=='$enddefinitions':break
 stream.close()
 if proc:proc.terminate();proc.wait()
 return names
def check(view,capture):
 names=names_in(capture);signals=[];bad=[]
 for line in view.read_text().splitlines():
  line=re.sub(r'^\+\{.*?\}\s*','',line)
  if line.startswith(('calculator_tb.','cpu_tb.','bench_tb.','integration_tb.')):
   signals.append(line)
   # An omitted range selects the whole vector in GTKWave.
   if line not in names:bad.append(line)
 if bad:raise SystemExit('FAIL '+str(view.relative_to(r))+': '+str(bad))
 print(f'PASS: {view.relative_to(r)} ({len(signals)} señales)',flush=True)
 return len(signals)
for name in (['base','v3','v4','v5']if a.all else[a.variant]):
 v=r/'femtoRV'/('fpga_'+name);b=v.parent/'build'/v.name;checked={}
 for view in sorted((v/'gtkwave').glob('*.gtkw')):
  capture=b/('unit/operands.vcd'if view.stem=='operandos'else'sim/calculator.fst')
  if view.stem=='operandos'and not capture.exists():continue
  checked[view.name]=check(view,capture)
 (b/'sim/waves_checked.json').write_text(json.dumps({'variant':name,'views':checked,'result':'PASS','source':'cabeceras de ondas generadas'},indent=2)+'\n')
if a.all:
 for view in [r/'femtoRV/test_femto2.gtkw',r/'femtoRV/sim/integration.gtkw']:
  check(view,r/'femtoRV/build/uart_irq_work_demo/integration.vcd')
 for v in ['base','v3','v4','v5']:
  for mode in ['polling','irq']:check(r/'tests/uart_concurrencia/uart.gtkw',r/'build/benchmark'/v/mode/'uart.vcd')
