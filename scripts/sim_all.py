from pathlib import Path
import subprocess,concurrent.futures
r=Path(__file__).resolve().parents[1];b=r/'build/verification';b.mkdir(parents=True,exist_ok=True)
def run(v):
 with (b/(v+'_waves.log')).open('w')as f:cp=subprocess.run(['python3',r/'femtoRV'/('fpga_'+v)/'scripts/run_tests.py','--target','system','--waves'],stdout=f,stderr=subprocess.STDOUT)
 print(('PASS'if cp.returncode==0 else'FAIL')+': ondas '+v,flush=True)
 return cp.returncode
with concurrent.futures.ThreadPoolExecutor(max_workers=2)as ex:codes=list(ex.map(run,['base','v3','v4','v5']))
raise SystemExit(any(codes))
