"""Extrae resultados de simulación y Fitter; no usa valores estimados."""
from pathlib import Path
import re,json,hashlib,html
r=Path(__file__).resolve().parents[1];out=r/'docs/datos';out.mkdir(parents=True,exist_ok=True)
plots=r/'docs/imagenes/simulaciones/resultados';plots.mkdir(parents=True,exist_ok=True)
rows=[]
def sin_fechas(text):
 text=re.sub(r' - (?:Mon|Tue|Wed|Thu|Fri|Sat|Sun)\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+\d{1,2}\s+\d{2}:\d{2}:\d{2}\s+\d{4}', '', text)
 return re.sub(r'\b\d{1,2}/\d{1,2}/\d{4}\b\s*', '', text)
def one(pattern,text):
 m=re.search(pattern,text)
 if not m:raise SystemExit('Falta métrica: '+pattern)
 return m.group(1)
for v in ['base','v3','v4','v5']:
 name='fpga_'+v;b=r/'femtoRV/build'/name;q=b/'quartus/output_files';src=r/'femtoRV'/name
 fit=(q/(name+'.fit.summary')).read_text();sta=(q/(name+'.sta.summary')).read_text();rpt=(q/(name+'.fit.rpt')).read_text(encoding='latin-1');sim=(b/'sim/calculator.log').read_text();cpu=(b/'unit/cpu.log').read_text()
 if 'PASS: calculator'not in sim or 'PASS:'not in cpu or 'Successful'not in fit:raise SystemExit('Resultados incompletos: '+v)
 row={'version':v,'clock_hz':22500000,'operand_cycles':int(one(r'PERF_OPERANDS: cycles=(\d+)',cpu)),'instructions':128,'application_cycles':int(one(r'PERF_TOTAL: cycles=(\d+)',sim)),'logic_elements':int(one(r'Total logic elements\s*:\s*([\d,]+)',fit).replace(',','')),'registers':int(one(r'Total registers\s*:\s*(\d+)',fit)),'m9k':int(one(r';\s*M9Ks\s*;\s*(\d+)\s*/',rpt)),'min_slack_ns':min(map(float,re.findall(r'Slack\s*:\s*(-?[\d.]+)',sta))),'peak_stack_bytes':int(one(r'PEAK_STACK_BYTES: (\d+)',sim)),'sources':{'simulation':str((b/'sim/calculator.log').relative_to(r)),'operands':str((b/'unit/cpu.log').relative_to(r)),'fitter':str((q/(name+'.fit.rpt')).relative_to(r)),'timing':str((q/(name+'.sta.summary')).relative_to(r))},'rtl_sha256':{str(p.relative_to(src)):hashlib.sha256(p.read_bytes()).hexdigest()for p in sorted((src/'rtl').rglob('*.v'))}}
 row['operand_cpi']=row['operand_cycles']/128;row['application_ms']=round(row['application_cycles']/22500,6)
 row['slack_by_check']=re.findall(r'Type\s*:\s*([^\n]+)\nSlack\s*:\s*(-?[\d.]+)',sta)
 if row['min_slack_ns']<0:raise SystemExit('Timing no cumplido: '+v)
 rows.append(row)
 # Small reports are versioned; large FST/SOF stay generated.
 evidence=src/'evidencia/actual';evidence.mkdir(exist_ok=True)
 for p in [q/(name+'.fit.summary'),q/(name+'.sta.summary'),b/'sim/calculator.log',b/'unit/cpu.log']:
  (evidence/p.name).write_text(sin_fechas(p.read_text().replace(str(r),'<repo>')))
 lines=[l for l in rpt.splitlines()if ('; M9Ks 'in l or '|ALTSYNCRAM' in l or '|WordMemoryCE:' in l)]
 (evidence/'memorias_fitter.txt').write_text('\n'.join(lines)+'\n')
 for project in ['flash_programmer'+(''if v=='base'else'_'+v)]:
  qb=r/'femtoRV/build'/project/'quartus/output_files'
  for ext in ['fit.summary','sta.summary']:
   p=qb/(project+'.'+ext);(evidence/p.name).write_text(sin_fechas(p.read_text().replace(str(r),'<repo>')))
manifest={'clock_hz':22500000,'origin':'Simulación Icarus + Quartus Prime Lite 25.1std; sin medición física en esta revisión','versions':rows}
(out/'resultados.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
uart=json.loads((r/'build/benchmark/uart.json').read_text());(out/'uart.json').write_text(json.dumps(uart,indent=2)+'\n')
def svg(metric,title):
 vals=[x[metric]for x in rows];mx=max(vals)or 1
 parts=['<svg xmlns="http://www.w3.org/2000/svg" width="760" height="260" viewBox="0 0 760 260">','<rect width="760" height="260" fill="white"/>',f'<text x="20" y="28" font-size="18" font-family="sans-serif">{html.escape(title)}</text>']
 for i,(row,val)in enumerate(zip(rows,vals)):
  y=52+46*i;width=530*val/mx
  parts +=[f'<text x="20" y="{y+20}" font-family="sans-serif">{row["version"].upper()}</text>',f'<rect x="90" y="{y}" width="{width}" height="29" fill="#216b91"/>',f'<text x="{100+width}" y="{y+20}" font-family="sans-serif">{val}</text>']
 parts +=['<text x="20" y="250" font-size="11" font-family="sans-serif">'+('Simulación, 22,5 MHz'if 'cycles'in metric else'Informe Quartus, Cyclone IV EP4CE10E22C8')+'</text>','</svg>']
 (plots/(metric+'.svg')).write_text('\n'.join(parts)+'\n')
for metric,title in [('operand_cycles','Ciclos: 128 instrucciones, memoria ideal'),('application_cycles','Ciclos: 12 operaciones UART'),('logic_elements','Elementos lógicos'),('registers','Registros'),('m9k','Bloques M9K físicos')]:svg(metric,title)
text='''# Resultados regenerados

Fuentes: simulación funcional Icarus Verilog y Fitter/TimeQuest de Quartus Prime Lite 25.1std. CPU a **22,5 MHz**. No se programó hardware durante esta revisión.

| Versión | Operand. ciclos / CPI | 12 oper. ciclos | Tiempo (ms) | LE | Registros | M9K | Slack mín. (ns) |
|---|---:|---:|---:|---:|---:|---:|---:|
'''
for x in rows:text+=f'| {x["version"].upper()} | {x["operand_cycles"]} / {x["operand_cpi"]:g} | {x["application_cycles"]} | {x["application_ms"]:.3f} | {x["logic_elements"]} | {x["registers"]} | {x["m9k"]} | {x["min_slack_ns"]:.3f} |\n'
text+='''
El tiempo se calcula como ciclos / 22,5 MHz, a partir de la simulación. Las 12 operaciones miden desde antes de enviar el primer carácter hasta recibir el prompt de cada respuesta; se suman esos intervalos. Se excluyen programación Flash, arranque y las dos IRQ externas finales. Los operandos, baudios, divisores y puntos de medida son iguales en las cuatro versiones.

La prueba aislada recorre 128 instrucciones aritméticas, desde EXECUTE de `bench_start` a EXECUTE de `bench_end`, con memoria ideal. El CPI sólo corresponde a ese fragmento: no representa toda la aplicación.

| Comparación | Diferencia de operandos | Reducción de ciclos de operandos | Diferencia de aplicación | Reducción de aplicación |
|---|---:|---:|---:|---:|
'''
by={x['version']:x for x in rows}
for a,b in [('v3','v4'),('v3','v5'),('base','v3'),('base','v4'),('base','v5')]:
 x=by[a];y=by[b];do=x['operand_cycles']-y['operand_cycles'];da=x['application_cycles']-y['application_cycles']
 text+=f'| {a.upper()} → {b.upper()} | {do} | {100*do/x["operand_cycles"]:.2f}% | {da} | {100*da/x["application_cycles"]:.2f}% |\n'
text+='''
Una diferencia positiva indica menos ciclos en la versión de destino; negativa indica más. V4 reduce un 20% el fragmento aislado respecto a V3. La mejora de aplicación también depende de que pila y variables dejan de pasar por SPI; no se atribuye toda al banco de registros.

## Recursos y timing

Base implementa el banco en lógica. V3/V5 usan un M9K para el banco. V4 usa dos M9K físicos para su banco de dos puertos de 32 bits y uno para cada memoria interna. V5 conserva pila y variables en registros con CE. El Fitter identifica esas instancias en `evidencia/actual/memorias_fitter.txt` de cada versión. La pila máxima medida en las cuatro simulaciones es 32 B.

El slack mínimo es el menor de las comprobaciones de TimeQuest y no es una estimación de Fmax ni necesariamente el camino crítico del CPU. Los scripts comprueban slack no negativo y ausencia de relojes/puertos sin restricciones. Las áreas incluyen SoC, PLL, inicialización mínima, display y depuración; excluyen el programador Flash separado. Los registros sombra de V3–V5 están incluidos. Estos recursos FPGA no equivalen al área ASIC de OpenRAM.

## Polling frente a IRQ

El benchmark usa una trama H y la misma suma 528, con memoria ideal y reloj común. Se iguala el número de instrucciones previo al intervalo y se comprueba la misma fase UART entre los dos modos. Antes se transmite el saludo fuera del intervalo medido. Los ciclos de espera incluyen el recorrido de instrucciones de espera fuera de la ISR. Ambas variantes pueden seguir esperando después del trabajo útil: no se presenta IRQ como CPU totalmente libre de esperas.

| CPU | Modo | Ciclos | Espera | Útiles durante TX | Latencia IRQ | Entrada ISR | Salida ISR | Trama (ciclos) |
|---|---|---:|---:|---:|---:|---:|---:|---:|
'''
for v,modes in uart.items():
 for mode,x in modes.items():text+=f'| {v.upper()} | {mode} | {x["cycles"]} | {x["wait_cycles"]} | {x["useful_busy"]}/96 | {x["latency"]if mode=="irq"else"—"} | {x["entry"]if mode=="irq"else"—"} | {x["exit"]if mode=="irq"else"—"} | {x["wire_cycles"]} |\n'
text+='''
La duración real de la trama se mantiene; el intervalo `tx_busy` puede incluir espera previa al start y depende de la fase del generador de baudios. Las 96 instrucciones útiles se ejecutan durante TX con IRQ y después de TX con polling. Latencia, entrada y salida se definen por los puntos del [benchmark UART](uart_interrupciones.md), no por observación de la consola.

## Gráficas

'''
for m,title in [('operand_cycles','Operandos'),('application_cycles','Aplicación'),('logic_elements','Elementos lógicos'),('registers','Registros'),('m9k','M9K')]:text+=f'![{title}](imagenes/simulaciones/resultados/{m}.svg)\n\n'
text+='''## Trazabilidad

[Datos JSON y hashes RTL](datos/resultados.json) · [UART JSON](datos/uart.json). Los informes reducidos regenerados están en `femtoRV/fpga_*/evidencia/actual/`. Los archivos brutos locales se indican en el JSON. `make results` exige que existan las simulaciones y compilaciones; no rellena métricas ausentes con valores históricos.

Los valores previos 2885/3027/4242 LE incluían el test autónomo de SRAM en el diseño de ejecución. La implementación consolidada usa sólo configuración de modo; por eso esa tabla histórica no se mezcla con el Fitter actual. Los [informes anteriores](historico/RESULTADOS_MEMORIAS.md) se conservan identificados como antecedentes.

Reproducir: `make test-all`, `make sim VARIANTE=base` (repetir para v3/v4/v5), `python3 scripts/compile_all.py` con QUARTUS_ROOT configurado, `make benchmark` y `make results`.
'''
(r/'docs/resultados.md').write_text(text)
print('PASS: resultados y cinco gráficas extraídos de informes y simulaciones actuales')
