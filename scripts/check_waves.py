"""Comprueba nombres GTKWave contra la cabecera VCD/FST real."""
from pathlib import Path
import argparse,subprocess,re,json
r=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--variant',choices=['base','v3','v4','v5'],default='base');a=p.parse_args()
v=r/'femtoRV'/('fpga_'+a.variant);fst=v.parent/'build'/v.name/'sim/calculator.fst'
if not fst.is_file():raise SystemExit('Ejecuta make sim VARIANTE='+a.variant)
proc=subprocess.Popen(['fst2vcd',str(fst)],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True)
scope=[];names=set()
for line in proc.stdout:
 parts=line.split()
 if not parts:continue
 if parts[0]=='$scope':scope.append(parts[2])
 elif parts[0]=='$upscope':scope.pop()
 elif parts[0]=='$var':
  name='.'.join(scope+[parts[4]]);names.add(name)
  if len(parts)>5 and parts[5].startswith('['):names.add(name+parts[5])
 elif parts[0]=='$enddefinitions':break
proc.stdout.close();proc.terminate();proc.wait()
checked={};bad=[]
for view in sorted((v/'gtkwave').glob('*.gtkw')):
 signals=[]
 for line in view.read_text().splitlines():
  line=re.sub(r'^\+\{.*?\}\s*','',line)
  if line.startswith('calculator_tb.'):
   signals.append(line)
   if line not in names:bad.append((view.name,line))
 checked[view.name]=len(signals)
if bad:raise SystemExit('FAIL: señales ausentes: '+str(bad))
out={'variant':a.variant,'views':checked,'result':'PASS','source':'cabecera FST generada'}
(v.parent/'build'/v.name/'sim/waves_checked.json').write_text(json.dumps(out,indent=2)+'\n')
print('PASS: GTKWave '+a.variant+' '+str(checked))
