from pathlib import Path
import subprocess
v=Path(__file__).resolve().parents[1];b=v.parent/'build'/v.name/'init_sim';b.mkdir(parents=True,exist_ok=True)
sources=[v/'rtl/SRAM23K256Init.v',v/'rtl/SRAM23K256SPI.v',v/'sim/sram23k256_model.v',v/'sim/init_tb.v']
for div in (1,2,16):
 for fault in (0,1,2,3):
  binary=b/f'div{div}_fault{fault}.vvp'
  subprocess.run(['iverilog','-g2012','-s','init_tb',f'-Pinit_tb.DIV={div}',f'-Pinit_tb.FAULT={fault}','-o',str(binary),*map(str,sources)],check=True)
  r=subprocess.run(['vvp',str(binary)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=30)
  (b/f'div{div}_fault{fault}.log').write_text(r.stdout)
  if r.returncode or 'PASS:' not in r.stdout:raise RuntimeError(r.stdout)
  print(r.stdout.strip())
