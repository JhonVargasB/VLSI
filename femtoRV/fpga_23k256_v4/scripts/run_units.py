#!/usr/bin/env python3
from pathlib import Path
import subprocess,json,os,sys
v=Path(__file__).resolve().parents[1]
name=json.loads((v/'VARIANT.json').read_text())['variant']
b=v.parent/'build'/('femto_23k256_'+name)/'unit';b.mkdir(parents=True,exist_ok=True)
vendor='--vendor' in sys.argv
iverilog=os.environ.get('IVERILOG','iverilog')
vvp=os.environ.get('VVP','vvp')
extra=[]
if vendor:
 q=Path(os.environ.get('QUARTUS_ROOT',str(Path.home()/'altera_lite/25.1std/quartus')))
 extra=['-DFPGA_M9K',q/'eda/sim_lib/altera_mf.v']
 if not extra[1].is_file():raise SystemExit('Quartus simulation library missing')
def run(args,**kwargs):return subprocess.run(list(map(str,args)),check=True,**kwargs)
run(['riscv64-unknown-elf-as','-march=rv32i_zicsr','-mabi=ilp32',v/'firmware/operand_bench.S','-o',b/'bench.o'])
run(['riscv64-unknown-elf-ld','-m','elf32lriscv','-Ttext=0','-o',b/'bench.elf',b/'bench.o'])
run(['riscv64-unknown-elf-objcopy','-O','verilog',b/'bench.elf',b/'operand_bench.hex'])
syms={line.split()[2]:int(line.split()[0],16) for line in subprocess.check_output(['riscv64-unknown-elf-nm',str(b/'bench.elf')],text=True).splitlines() if len(line.split())==3}
rtl=[v/'rtl/femtorv32_quark_un_irq.v']+([] if name=='base' else [v/'rtl/RegisterFiles.v',v/'rtl/M9KMacros.v'])
run([iverilog,'-g2012',*extra,'-s','cpu_tb',f'-Pcpu_tb.START={syms["bench_start"]}',f'-Pcpu_tb.FINISH={syms["bench_end"]}','-o',b/'cpu.vvp',*rtl,v/'sim/cpu_tb.v'])
output=subprocess.check_output([vvp,str(b/'cpu.vvp')],cwd=b,text=True)
(b/('cpu_vendor.log' if vendor else 'cpu.log')).write_text(output);print(output.strip(),flush=True)
if name in ['v4','v5']:
 run([iverilog,'-g2012',*extra,'-s','memory_tb',f'-Pmemory_tb.V5={1 if name=="v5" else 0}','-o',b/'memory.vvp',v/'rtl/SmallDataMemories.v',v/'rtl/M9KMacros.v',v/'sim/memory_tb.v'])
 output=subprocess.check_output([vvp,str(b/'memory.vvp')],text=True)
 (b/('memory_vendor.log' if vendor else 'memory.log')).write_text(output);print(output.strip(),flush=True)
