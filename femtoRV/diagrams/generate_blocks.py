#!/usr/bin/env python3
"""Diagramas de bloques con puertos explícitos. Requiere Graphviz."""
from html import escape
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parent


def block(key, title, inputs, outputs, color='#e5efff'):
    rows = []
    for n in range(max(len(inputs), len(outputs))):
        cells = []
        for ports, align in ((inputs, 'LEFT'), (outputs, 'RIGHT')):
            if n < len(ports):
                port, label = ports[n]
                cells.append(f'<TD PORT="{port}" ALIGN="{align}">{escape(label)}</TD>')
            else:
                cells.append('<TD> </TD>')
        rows.append('<TR>' + ''.join(cells) + '</TR>')
    return f'''{key} [label=<<TABLE BORDER="1" CELLBORDER="0" CELLSPACING="0" CELLPADDING="8" COLOR="#325272">
    <TR><TD COLSPAN="2" BGCOLOR="{color}"><B>{escape(title)}</B></TD></TR>
    <TR><TD ALIGN="LEFT"><FONT COLOR="#777777">ENTRADAS</FONT></TD><TD ALIGN="RIGHT"><FONT COLOR="#777777">SALIDAS</FONT></TD></TR>
    {''.join(rows)}</TABLE>>];'''


def render(name, title, blocks, wires, footer):
    source = '''digraph G {
    graph [rankdir=LR, splines=polyline, nodesep=0.7, ranksep=1.1, bgcolor="white", pad=0.4, fontname="DejaVu Sans", fontsize=22, labelloc=t];
    node [shape=plain, fontname="DejaVu Sans", fontsize=12];
    edge [color="#315e9b", penwidth=1.6, arrowsize=0.8];
    '''
    import json
    source += 'label=' + json.dumps(title + '\n' + footer, ensure_ascii=False) + ';\n'
    source += '\n'.join(blocks)
    for start, end in wires:
        source += f'\n{start}:e -> {end}:w;'
    source += '\n}\n'
    dot = ROOT / (name + '.dot')
    dot.write_text(source)
    for fmt in ('svg', 'pdf', 'png'):
        subprocess.run(['dot', '-T' + fmt, str(dot), '-o', str(ROOT / (name + '.' + fmt))], check=True)


render('04_bloques_sistema', 'FemtoRV · diagrama de bloques del sistema actual', [
    block('cpu', 'CPU · FemtoRV32', [('clk','clk [1]'),('reset','reset [1] ← resetn'),('rdata','mem_rdata [31:0]'),('rb','mem_rbusy [1]'),('wb','mem_wbusy [1]'),('irq','interrupt_request [1] · sin conectar')], [('addr','mem_addr [31:0]'),('rd','mem_rstrb [1]'),('wd','mem_wdata [31:0]'),('wm','mem_wmask [3:0]')]),
    block('decode', 'DIRECCIONES Y SOLICITUDES · lógica de femto.v', [('addr','mem_address [31:0]'),('rd','rd = mem_rstrb [1]'),('wd','mem_wdata [31:0]'),('wm','mem_wmask [3:0]')], [('fa','mem_address [21:2] · 20 bits'),('fr','cs[0] & rd [1]'),('ra','mem_address [21:2] · 20 bits'),('rr','cs[6] & rd [1]'),('rw','cs[6] & wr [1]'),('rwd','mem_wdata [31:0]'),('ua','mem_address [4:0] · 5 bits'),('uc','cs[5] [1]'),('uw','wr = |mem_wmask [1]'),('uwd','mem_wdata [7:0] · 8 bits'),('cs','cs [6:0]')], '#e2f4eb'),
    block('flash', 'FLASH · MappedSPIFlash', [('a','word_address [19:0]'),('r','rstrb [1]'),('mi','MISO [1]'),('clk','clk [1]'),('rst','reset [1] ← resetn')], [('d','rdata [31:0] → RAM_rdata'),('b','rbusy [1]'),('ck','CLK [1] → spi_clk'),('cs','CS_N [1] → spi_cs_n'),('mo','MOSI [1] → spi_mosi')]),
    block('ram', 'RAM · MappedSPIRAM', [('a','word_address [19:0]'),('r','rd [1]'),('w','wr [1]'),('wd','wdata [31:0]'),('mi','MISO [1]'),('clk','clk [1]'),('rst','reset [1] ← resetn')], [('d','rdata [31:0] → dpram_dout'),('rb','rbusy [1]'),('wb','wbusy [1]'),('ck','CLK [1] → spi_clk_ram'),('cs','CS_N [1] → spi_cs_n_ram'),('mo','MOSI [1] → spi_mosi_ram')]),
    block('uart', 'UART · peripheral_uart', [('a','addr [4:0]'),('c','cs [1]'),('w','wr [1]'),('d','d_in [7:0]'),('rx','uart_rx [1] ← RXD'),('clk','clk [1]'),('rst','rst [1] ← !resetn')], [('rd','d_out [31:0] → uart_dout'),('tx','uart_tx [1] → TXD'),('led','ledout [1] → LEDS')]),
    block('mux', 'RESPUESTA · lógica de femto.v', [('f','RAM_rdata [31:0]'),('r','dpram_dout [31:0]'),('u','uart_dout [31:0]'),('cs','cs [6:0]'),('fb','mapped_spi_flash_rbusy [1]'),('rb','spi_ram_rbusy [1]'),('wb','spi_ram_wbusy [1]')], [('d','mem_rdata [31:0] · MUX'),('rbout','mem_rbusy [1] · OR'),('wbout','mem_wbusy [1] · conexión directa')], '#e2f4eb'),
    block('fchip', 'FLASH SPI EXTERNA', [('ck','SCK [1]'),('cs','CS_N [1]'),('di','Entrada serie [1]')], [('do','Salida serie [1]')], '#fff0d5'),
    block('rchip', 'RAM SPI EXTERNA', [('ck','SCK [1]'),('cs','CS_N [1]'),('di','Entrada serie [1]')], [('do','Salida serie [1]')], '#fff0d5'),
], [
    ('cpu:addr','decode:addr'),('cpu:rd','decode:rd'),('cpu:wd','decode:wd'),('cpu:wm','decode:wm'),
    ('decode:fa','flash:a'),('decode:fr','flash:r'),('decode:ra','ram:a'),('decode:rr','ram:r'),('decode:rw','ram:w'),('decode:rwd','ram:wd'),
    ('decode:ua','uart:a'),('decode:uc','uart:c'),('decode:uw','uart:w'),('decode:uwd','uart:d'),
    ('flash:d','mux:f'),('ram:d','mux:r'),('uart:rd','mux:u'),('decode:cs','mux:cs'),('flash:b','mux:fb'),('ram:rb','mux:rb'),('ram:wb','mux:wb'),
    ('mux:d','cpu:rdata'),('mux:rbout','cpu:rb'),('mux:wbout','cpu:wb'),
    ('flash:ck','fchip:ck'),('flash:cs','fchip:cs'),('flash:mo','fchip:di'),('fchip:do','flash:mi'),
    ('ram:ck','rchip:ck'),('ram:cs','rchip:cs'),('ram:mo','rchip:di'),('rchip:do','ram:mi'),
], 'Puertos reales y anchos explícitos · clk/reset y pines UART se indican en el bloque para evitar cables repetidos.\nVerde: lógica agrupada, no submódulo. Naranja: memorias esperadas por FemtoRV; no es la adaptación a Cyclone IV.')

render('05_bloques_cpu_interfaz', 'CPU FemtoRV32 · interfaz externa completa', [
    block('control','CONTROL EXTERNO', [], [('clk','clk [1]'),('reset','reset [1] · activo en 0'),('irq','interrupt_request [1]')], '#fff0d5'),
    block('cpu','CPU · FemtoRV32', [('clk','clk [1]'),('reset','reset [1]'),('irq','interrupt_request [1]'),('rdata','mem_rdata [31:0]'),('rb','mem_rbusy [1]'),('wb','mem_wbusy [1]')], [('addr','mem_addr [31:0]'),('wdata','mem_wdata [31:0]'),('wm','mem_wmask [3:0]'),('rd','mem_rstrb [1]')]),
    block('system','MEMORIAS / PERIFÉRICOS / INTERCONEXIÓN', [('addr','Dirección [31:0]'),('wdata','Datos de escritura [31:0]'),('wm','Máscara de escritura [3:0]'),('rd','Solicitud de lectura [1]')], [('rdata','Datos de lectura [31:0]'),('rb','Lectura ocupada [1]'),('wb','Escritura ocupada [1]')], '#e2f4eb'),
], [('control:clk','cpu:clk'),('control:reset','cpu:reset'),('control:irq','cpu:irq'),('cpu:addr','system:addr'),('cpu:wdata','system:wdata'),('cpu:wm','system:wm'),('cpu:rd','system:rd'),('system:rdata','cpu:rdata'),('system:rb','cpu:rb'),('system:wb','cpu:wb')], 'Fuente: OpenLane/src/femtorv32_quark_un_irq.v · flecha = dirección de la señal.\nEn femto.v, interrupt_request está sin conectar; aquí se muestra el puerto disponible de la CPU.')

print('Diagramas de bloques 04 y 05 generados.')
