#!/usr/bin/env python3
from pathlib import Path
import json,re,hashlib
v=Path(__file__).resolve().parents[1]
name=json.loads((v/'VARIANT.json').read_text())['variant']
b=v.parent/'build'/('memoria_'+name)
q=b/'quartus/output_files'
fit=(q/('memoria_'+name+'.fit.summary')).read_text()
report=(q/('memoria_'+name+'.fit.rpt')).read_text(errors='replace')
sta=(q/('memoria_'+name+'.sta.summary')).read_text()
log=(b/'sim/test.log').read_text()
unit=(b/'unit/cpu.log').read_text()
def number(label):return int(re.search(re.escape(label)+r'\s*:\s*([\d,]+)',fit).group(1).replace(',',''))
clocks=re.findall(r'Type\s*:\s*([^\n]+)\nSlack\s*:\s*(-?[\d.]+)',sta)
rams=[]
start=report.index('; Fitter RAM Summary')
for line in report[start:].splitlines():
 if line.startswith('Note:'):break
 if '|ALTSYNCRAM' in line:
  f=[x.strip()for x in line.split(';')][1:]
  rams.append(dict(name=f[0],type=f[1],mode=f[2],clock_mode=f[3],a_depth=f[4],a_width=f[5],b_depth=f[6],b_width=f[7],implementation_bits=int(f[17]),m9k=int(f[18])))
assert 'PASS: calculator' in log and 'PASS: distinct' in unit
assert min(float(value)for _,value in clocks)>=0
cycles=int(re.search(r'PERF_TOTAL: cycles=(\d+)',log).group(1))
result={'variant':name,'base_commit':'0fd1554e6b5d7c832c81f12f2c9b65e7e854ad55','clock_hz':22500000,
 'calculation_cycles':cycles,'calculation_time_ms':cycles/22500,
 'calculation_cases':[{'expression':x,'cycles':int(c)}for x,c in re.findall(r'PERF_CALC: (.+) cycles=(\d+)',log)],
 'operand_cycles':int(re.search(r'PERF_OPERANDS: cycles=(\d+)',unit).group(1)),
 'operand_instructions':128,'logic_elements':number('Total logic elements'),'registers':number('Total registers'),
 'memory_bits':number('Total memory bits'),'m9k':sum(x['m9k']for x in rams),
 'minimum_setup_slack_ns':min(float(value)for kind,value in clocks if ' Setup 'in kind),
 'minimum_hold_slack_ns':min(float(value)for kind,value in clocks if ' Hold 'in kind),
 'ram_implementation':rams,'irq_restorations':int(re.search(r'ISR_RESTORED: (\d+)',log).group(1)),
 'peak_stack_bytes':int(re.search(r'PEAK_STACK_BYTES: (\d+)',log).group(1)),
 'rx_bytes':67,'expressions':12,'uart_baud':115200,
 'source':{'cycles':'RTL simulation','resources':'Quartus Fitter','timing':'Quartus TimeQuest','board':'NOT PROGRAMMED, per explicit user request'},
 'sof_relative_path':str((q/('memoria_'+name+'.sof')).relative_to(v.parent)),
 'sof_sha256':hashlib.sha256((q/('memoria_'+name+'.sof')).read_bytes()).hexdigest(),
 'rtl_sha256':{str(p.relative_to(v)):hashlib.sha256(p.read_bytes()).hexdigest()for p in sorted((v/'rtl').rglob('*.v'))}}
(b/'metrics.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
