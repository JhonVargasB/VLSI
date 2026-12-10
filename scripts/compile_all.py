from pathlib import Path
import subprocess,concurrent.futures,os
r=Path(__file__).resolve().parents[1];b=r/'build/compilation';b.mkdir(parents=True,exist_ok=True)
def run(v):
 with (b/(v+'.log')).open('w') as f:
  cp=subprocess.run(['make','-C',str(r/'femtoRV'/('fpga_'+v)),'compile_programmer','compile_system'],stdout=f,stderr=subprocess.STDOUT)
 print(('PASS' if cp.returncode==0 else 'FAIL')+': Quartus '+v,flush=True)
 return cp.returncode
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
 codes=list(ex.map(run,['base','v3','v4','v5']))
raise SystemExit(any(codes))
