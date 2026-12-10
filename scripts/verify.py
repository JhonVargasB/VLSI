"""Pruebas funcionales, sin Quartus ni hardware."""
import argparse,subprocess,sys,json,time,threading,concurrent.futures
from pathlib import Path
r=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--variant',choices=['base','v3','v4','v5'],default='base');p.add_argument('--all',action='store_true');a=p.parse_args()
b=r/'build/verification';b.mkdir(parents=True,exist_ok=True)
results=[];lock=threading.Lock()
def run(name,args):
 start=time.monotonic();log=b/(name+'.log')
 with log.open('w')as f:cp=subprocess.run(list(map(str,args)),cwd=r,stdout=f,stderr=subprocess.STDOUT)
 entry={'test':name,'pass':cp.returncode==0,'seconds':round(time.monotonic()-start,3),'log':str(log.relative_to(r))}
 with lock:
  results.append(entry)
  (b/'tests.json').write_text(json.dumps(results,indent=2)+'\n')
 print(('PASS'if entry['pass']else'FAIL')+': '+name,flush=True)
 if cp.returncode:print(log.read_text()[-6000:]);raise SystemExit(cp.returncode)
def variant_tests(name):
 v=r/'femtoRV'/('fpga_'+name)
 for script,extra in [('run_units.py',[]),('run_tests.py',['--target','unit']),('test_init.py',[]),('test_ram_asm.py',[]),('run_tests.py',['--target','system'])]:
  run(name+'_'+script.replace('.py','')+('_'+extra[-1]if extra else''),[sys.executable,v/'scripts'/script,*extra])
 if name=='base':
  run('pico_client',[sys.executable,v/'sim/test_pico_client.py'])
  run('pico_sequence',[sys.executable,v/'scripts/test_pico_sequence.py'])
 if name=='v5':
  run('v5_repeated',[sys.executable,v/'scripts/repeated_operations.py'])
  run('firmware_mismatch',[sys.executable,v/'scripts/test_layout_mismatch.py'])
with concurrent.futures.ThreadPoolExecutor(max_workers=2)as pool:
 list(pool.map(variant_tests,['base','v3','v4','v5']if a.all else[a.variant]))
if a.all:
 run('generic_spi_irq_concurrency',['make','-C','femtoRV','test'])
 run('probe_full_array',[sys.executable,r/'femtoRV/fpga_base/scripts/run_tests.py','--target','probe'])
 run('uart_polling_irq',[sys.executable,r/'scripts/benchmark.py'])
print(f'PASS: {len(results)} grupos de pruebas')
