#!/usr/bin/env python3
"""Láminas de bloques de la versión IRQ elegida; no modifica RTL ni diagramas previos."""
from pathlib import Path
import hashlib
import json
import subprocess
from reportlab.graphics.shapes import Drawing, Rect, Line, String, Polygon, Circle
from reportlab.graphics import renderPDF, renderSVG
from reportlab.lib.colors import HexColor, white

PROJECT = Path(__file__).resolve().parents[1]
OUT = PROJECT / 'diagrams/estudio/cpu_irq_actual'
OUT.mkdir(parents=True, exist_ok=True)
CPU = 'OpenLane/src/femtorv32_quark_un_irq.v'
BLUE, GREEN, RED, GRAY = '#245780', '#177a60', '#b33d32', '#536573'


class Sheet:
    W, H = 2100, 1550

    def __init__(self, title, subtitle):
        self.d = Drawing(self.W, self.H)
        self.d.add(Rect(0, 0, self.W, self.H, fillColor=white, strokeColor=None))
        self.text(55, 60, title, 31, bold=True)
        self.text(55, 101, subtitle, 18, GRAY)

    def text(self, x, y, value, size=18, color='#1b2935', bold=False, anchor='start'):
        self.d.add(String(x, self.H-y, value,
                          fontName='Helvetica-Bold' if bold else 'Helvetica',
                          fontSize=size, fillColor=HexColor(color), textAnchor=anchor))

    def box(self, x, y, w, h, title, lines=(), fill='#edf4fc', color=BLUE, size=18):
        self.d.add(Rect(x, self.H-y-h, w, h, fillColor=HexColor(fill),
                        strokeColor=HexColor(color), strokeWidth=2))
        self.text(x+18, y+34, title, 22, color, bold=True)
        for index, line in enumerate(lines):
            self.text(x+18, y+73+index*29, line, size)

    def wire(self, points, label='', at=None, color=BLUE, width=2, dashed=False):
        for a, b in zip(points, points[1:]):
            line = Line(a[0], self.H-a[1], b[0], self.H-b[1],
                        strokeColor=HexColor(color), strokeWidth=width)
            if dashed:
                line.strokeDashArray = [7, 5]
            self.d.add(line)
        (px, py), (x, y) = points[-2:]
        dx, dy = x-px, y-py
        length = (dx*dx+dy*dy)**0.5
        ux, uy = dx/length, dy/length
        self.d.add(Polygon([x, self.H-y, x-12*ux+5*uy, self.H-(y-12*uy-5*ux),
                            x-12*ux-5*uy, self.H-(y-12*uy+5*ux)],
                           fillColor=HexColor(color), strokeColor=None))
        if label:
            lx, ly = at or ((points[0][0]+points[1][0])/2, points[0][1]-13)
            self.text(lx, ly, label, 17, color, anchor='middle')

    def dot(self, x, y, color=BLUE):
        self.d.add(Circle(x, self.H-y, 4, fillColor=HexColor(color), strokeColor=None))

    def save(self, name):
        renderSVG.drawToFile(self.d, str(OUT / (name+'.svg')))
        renderPDF.drawToFile(self.d, str(OUT / (name+'.pdf')))
        subprocess.run(['pdftoppm', '-scale-to', '2100', '-singlefile', '-png',
                        str(OUT / (name+'.pdf')), str(OUT / name)], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


s = Sheet('01 · CPU IRQ: interfaz y conexiones actuales',
          'Fuente local: '+CPU+' | Integración: OpenLane/src/femto.v | ADDR_WIDTH = 24')
s.box(650, 220, 790, 920, 'FemtoRV32 · instancia CPU', [], fill='#f7faff')
s.box(835, 355, 420, 160, 'Ruta de datos existente',
      ['registerFile: 32 x 32 bits', 'ALU, LOAD/STORE y PC[23:0]'])
s.box(835, 575, 420, 175, 'Control de ejecución',
      ['state[3:0] = 1, 2, 4, 8', 'FETCH / WAIT / EXECUTE / ESPERA',
       'Decodificación de instr[31:2]'], size=17)
s.box(835, 810, 420, 235, 'Interrupciones y CSR',
      ['interrupt_request_sticky [1]', 'mstatus [1], mcause [1]',
       'mtvec[23:0], mepc[23:0]', 'cycles[63:0]'], fill='#e8f4ed', color=GREEN)
inputs = [
    (340, 'clk [1]', 'clk', 'Reloj del sistema; registros en posedge'),
    (460, 'resetn [1]', 'reset', 'Reset síncrono activo en 0 dentro del CPU'),
    (610, 'mem_rdata[31:0]', 'mem_rdata', 'Desde el MUX de Flash / RAM / UART'),
    (730, 'mapped_spi_flash_rbusy | spi_ram_rbusy [1]', 'mem_rbusy', 'OR combinacional de las dos memorias'),
    (850, 'spi_ram_wbusy [1]', 'mem_wbusy', 'Desde mapped_spi_ram.wbusy'),
]
for y, net, port, desc in inputs:
    s.wire([(45, y), (650, y)], net, at=(345, y-16))
    s.text(55, y+29, desc, 16, GRAY)
    s.text(666, y+6, port, 16)
outputs = [
    (340, 'mem_addr', 'mem_address[31:0]', 'A decodificador y direcciones de periféricos'),
    (490, 'mem_rstrb', 'mem_rstrb [1]', 'rd = mem_rstrb; solicitudes Flash y RAM'),
    (640, 'mem_wdata', 'mem_wdata[31:0]', '32 bits a RAM; [7:0] a UART'),
    (790, 'mem_wmask', 'mem_wmask[3:0]', 'wr = |mem_wmask; habilitación de escritura'),
]
for y, port, net, desc in outputs:
    s.text(1423, y+6, port, 16, anchor='end')
    s.wire([(1440, y), (2050, y)], net, at=(1740, y-16))
    s.text(1460, y+29, desc, 16, GRAY)
s.box(45, 970, 490, 145, 'Entrada IRQ sin fuente conectada',
      ['femto.v omite interrupt_request.', 'La UART no tiene puerto de salida IRQ.'],
      fill='#fff1ee', color=RED, size=17)
s.wire([(570, 1030), (650, 1030)], color=RED, dashed=True)
s.text(666, 1036, 'interrupt_request', 16, RED)
s.text(45, 1157, 'interrupt_request [1]: petición activa en 1. El trazo discontinuo marca el puerto pendiente.', 20, RED)
s.text(55, 1240, 'Qué cambia respecto al CPU sin IRQ', 25, bold=True)
s.text(65, 1283, 'La nueva interfaz añade interrupt_request [1]. El bus de memoria conserva sus puertos y anchos.', 21)
s.text(65, 1326, 'mtvec, mepc, mstatus, mcause y la selección del PC son conexiones DENTRO del CPU.', 21)
s.text(65, 1369, 'interrupt_accepted es interno: no hay puerto ACK hacia el periférico ni controlador PLIC.', 21)
s.text(65, 1428, 'Este dibujo describe lo que existe; no propone aún una conexión UART-CPU ni cambia el RTL.', 20, GREEN)
s.save('01_interfaz_cpu_irq')

s = Sheet('02 · Dentro del CPU: petición, aceptación y selección del PC',
          'Bloques funcionales dentro de FemtoRV32; no son módulos Verilog separados. Vectores con ADDR_WIDTH = 24.')
s.box(70, 215, 480, 200, 'Memoria de petición',
      ['interrupt_request_sticky [1]', 'Se actualiza en posedge clk.', 'Entrada: interrupt_request [1]'])
s.box(770, 215, 560, 200, 'Condición de atención',
      ['interrupt [1] =', 'interrupt_request_sticky', '& mstatus & ~mcause'], fill='#e8f4ed', color=GREEN)
s.box(1570, 215, 460, 200, 'Aceptación en EXECUTE',
      ['interrupt_accepted [1] =', "interrupt & (state == 4'b0100)", 'No sale del CPU.'], size=18)
s.wire([(550, 295), (770, 295)], 'sticky [1]', at=(660, 275))
s.wire([(1330, 295), (1570, 295)], 'interrupt [1]', at=(1450, 275), color=GREEN)
s.dot(1430, 295, GREEN)
s.wire([(1800, 415), (1800, 470), (310, 470), (310, 415)],
       'interrupt_accepted [1]: limpia la petición retenida si request = 0', at=(1000, 453))
s.text(70, 530, 'sticky_next = interrupt_request | (interrupt_request_sticky & ~interrupt_accepted)', 21, bold=True)
s.box(70, 585, 550, 170, 'Escritura de mstatus',
      ['Dato: CSR_write[3] (1 bit).', 'EN: EXECUTE & isCSRwrite & sel_mstatus.',
       'mcause se actualiza por IRQ / retorno.'], size=18)
s.box(770, 585, 560, 170, 'Registros de control',
      ['mstatus [1]: MIE, visible en bit 3.', 'mcause [1]: atención, visible en bit 31.', 'Con mcause=1 no se acepta otra IRQ.'], fill='#e8f4ed', color=GREEN)
s.wire([(620, 665), (770, 665)], 'CSR_write[3]', at=(695, 645))
s.wire([(1070, 585), (1070, 415)], 'mstatus [1], mcause [1]', at=(1250, 555), color=GREEN)
s.text(1500, 520, 'Cruce sin punto: redes distintas.', 17, GRAY)
s.wire([(1430, 295), (1430, 800), (1515, 800), (1515, 850)],
       'interrupt [1]', at=(1575, 780), color=GREEN)
s.box(70, 850, 460, 170, 'mtvec[23:0]',
      ['Dirección de la ISR (CSR 0x305).', 'D = CSR_write[23:0].', 'EN: EXECUTE & isCSRwrite & sel_mtvec'], size=17)
s.box(70, 1125, 460, 170, 'mepc[23:0]',
      ['Dirección de continuación.', 'D = PC_new[23:0].', 'EN: interrupt_accepted [1]'], size=18)
s.box(770, 1090, 470, 245, 'Selección de PC_new[23:0]',
      ['Prioridad del código:', '1. isJALR: {aluPlus[23:1], 0}', '2. jumpToPCplusImm: PCplusImm',
       '3. interrupt_return: mepc', '4. PCplus4'], size=18)
s.box(1430, 850, 260, 445, 'MUX IRQ',
      ['interrupt = 1:', 'mtvec[23:0]', '', 'interrupt = 0:', 'PC_new[23:0]'], fill='#fff2dc', size=18)
s.box(1830, 1000, 220, 170, 'PC[23:0]', ['posedge clk', 'EN: EXECUTE'], size=18)
s.wire([(530, 935), (1430, 935)], 'mtvec[23:0] (24 bits)', at=(975, 915), width=3)
s.wire([(530, 1210), (770, 1210)], 'mepc[23:0]', at=(650, 1190), width=3)
s.wire([(1240, 1220), (1430, 1220)], 'PC_new[23:0]', at=(1340, 1200), width=3)
s.dot(1335, 1220)
s.wire([(1335, 1220), (1335, 1380), (300, 1380), (300, 1295)],
       'PC_new[23:0] guardado al aceptar (incluye saltos; no siempre PC + 4)', at=(870, 1360), width=3)
s.wire([(1690, 1085), (1830, 1085)], '24 bits', at=(1760, 1065), width=3)
s.text(65, 1450, 'interrupt_return [1] = isSYSTEM & funct3Is[0]. El código no comprueba toda la codificación de MRET.', 20)
s.text(65, 1492, 'reset=0: sticky, mstatus, mcause, mtvec y mepc a 0; PC a RESET_ADDR[23:0].', 20, GRAY)
s.save('02_interrupcion_y_pc')

s = Sheet('03 · Dentro del CPU: conexiones de los CSR',
          'CSR es una ruta interna de instrucciones SYSTEM; no usa direcciones de periféricos ni el bus SPI.')
s.box(65, 225, 540, 245, 'Decodificación combinacional',
      ['instr[31:20] (12 bits): dirección CSR.', 'instr[19:15] (5 bits): índice / inmediato.',
       'instr[14:12] (3 bits): operación.', 'isSYSTEM [1], isCSRwrite [1]', 'sel_mstatus / sel_mtvec / sel_* [1]'])
s.box(850, 225, 550, 245, 'Cálculo de CSR_write[31:0]',
      ['CSR_modifier = inmediato u rs1.', 'CSRRW: CSR_modifier', 'CSRRS: CSR_read | CSR_modifier',
       'CSRRC: CSR_read & ~CSR_modifier'], fill='#fff2dc')
s.wire([(605, 335), (850, 335)], 'instr[14:12], [19:15]', at=(725, 315))
s.wire([(1510, 335), (1400, 335)], color=BLUE)
s.text(1535, 341, 'rs1[31:0] desde operando del banco general', 18)
s.box(850, 670, 550, 320, 'CSR implementados',
      ['mstatus: 1 bit, escritura CSR_write[3].', 'mtvec: 24 bits, escritura CSR_write[23:0].',
       'mepc: 24 bits, escrito por la IRQ.', 'mcause: 1 bit, escrito por IRQ / retorno.',
       'cycles[63:0]: contador, cada posedge.', 'Solo mstatus y mtvec se escriben por CSR.'], fill='#e8f4ed', color=GREEN)
s.wire([(1125, 470), (1125, 670)], 'CSR_write[31:0]', at=(1315, 570), width=3)
s.wire([(350, 470), (350, 755), (850, 755)],
       'EXECUTE & isCSRwrite & sel_mstatus / sel_mtvec', at=(390, 725), color=GREEN)
s.wire([(570, 470), (570, 1035)], 'sel_* [1 cada una]', at=(460, 1005), color=GREEN)
s.box(65, 1035, 540, 280, 'Lectura: CSR_read[31:0]',
      ['mstatus: {28\'b0, mstatus, 3\'b0}', "mcause: {mcause, 31'b0}",
       'mtvec y mepc: extensión de 24 a 32.', 'sel_cycles: cycles[31:0]',
       'sel_cyclesh: cycles[63:32]'])
s.wire([(850, 890), (710, 890), (710, 1110), (605, 1110)], 'Valores CSR', at=(715, 870), width=3)
s.wire([(65, 1165), (25, 1165), (25, 550), (900, 550), (900, 470)],
       'CSR_read[31:0] realimenta SET / CLEAR', at=(530, 530), width=3)
s.box(1515, 1035, 520, 280, 'Ruta al banco general',
      ['isSYSTEM selecciona CSR_read', 'dentro de writeBackData[31:0].',
       'Destino: registerFile[rdId[4:0]].', 'EN: writeBack & (rdId != 0).', 'Escritura en posedge clk.'])
s.wire([(605, 1235), (1515, 1235)], 'CSR_read[31:0] (32 bits)', at=(1060, 1215), width=3)
s.text(65, 1410, 'Ejemplo: csrw mtvec,t0 carga la dirección de la ISR; csrsi mstatus,8 activa MIE.', 21)
s.text(65, 1453, 'Los nombres de bloques son agrupaciones de lógica del mismo archivo, no instancias nuevas.', 20, GRAY)
s.text(65, 1496, 'Implementación simplificada de CSR / IRQ. Cruces sin punto: redes distintas.', 20, GRAY)
s.save('03_ruta_csr')

metadata = {'fecha_revision': '2026-12-07', 'ADDR_WIDTH': 24,
            'archivos': {name: hashlib.sha256((PROJECT/name).read_bytes()).hexdigest()
                         for name in [CPU, 'OpenLane/src/femto.v', 'OpenLane/src/perip_uart.v']}}
(OUT / 'fuentes_revision.json').write_text(json.dumps(metadata, indent=2)+'\n')
print('Generados 3 diagramas PNG/SVG/PDF en', OUT)
