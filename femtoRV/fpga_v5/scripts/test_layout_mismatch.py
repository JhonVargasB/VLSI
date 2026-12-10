from pathlib import Path
import subprocess
root=Path(__file__).resolve().parents[2];v=root/'fpga_v5'
for wrong,suffix in [(1,''),(0,'_v5')]:
 b=root/'build/uart_layout_mismatch'/('wrong' if wrong else 'correct');b.mkdir(parents=True,exist_ok=True)
 subprocess.run(['python3',str(root/('fpga_base' if wrong else 'fpga_v5')/'scripts/build_firmware.py'),'--output',str(b)],check=True)
 blocks=(b/'image_blocks.txt').read_text().strip()
 sources=sorted((v/'rtl').glob('*.v'))+sorted((v/'rtl/shared').glob('*.v'))+[v/'sim/flash_model.v',v/'sim/sram23k256_model.v',v/'sim/layout_mismatch_tb.v']
 subprocess.run(['iverilog','-g2012','-DSIM_CLOCK_22M5','-s','layout_mismatch_tb',f'-Playout_mismatch_tb.BLOCKS={blocks}',f'-Playout_mismatch_tb.WRONG={wrong}','-o',str(b/'test.vvp'),*map(str,sources)],check=True)
 result=subprocess.run(['vvp',str(b/'test.vvp')],cwd=b,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=300)
 (b/'test.log').write_text(result.stdout);print(result.stdout)
 if result.returncode or 'PASS:' not in result.stdout:raise SystemExit(1)
