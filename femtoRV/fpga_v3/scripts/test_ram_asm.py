from pathlib import Path
import subprocess
v=Path(__file__).resolve().parents[1];root=v.parent;b=root/'build'/v.name/'ram_asm_sim';b.mkdir(parents=True,exist_ok=True)
subprocess.run(['python3',str(v/'scripts/build_firmware.py'),'--source','ram_test','--ram-test-words','32','--output',str(b)],check=True)
blocks=int((b/'image_blocks.txt').read_text())
sources=sorted((v/'rtl').glob('*.v'))+sorted((v/'rtl/shared').glob('*.v'))+[v/'sim/flash_model.v',v/'sim/sram23k256_model.v',v/'sim/ram_asm_tb.v']
for fault in (0,5):
 binary=b/f'test{fault}.vvp';subprocess.run(['iverilog','-g2012','-DSIM_CLOCK_22M5','-s','ram_asm_tb',f'-Pram_asm_tb.BLOCKS={blocks}',f'-Pram_asm_tb.FAULT={fault}','-o',str(binary),*map(str,sources)],check=True)
 with (b/f'fault{fault}.log').open('w')as f:r=subprocess.run(['vvp',str(binary)],cwd=b,stdout=f,stderr=subprocess.STDOUT,timeout=300)
 text=(b/f'fault{fault}.log').read_text();print(text)
 if r.returncode or 'PASS:' not in text:raise SystemExit(1)
