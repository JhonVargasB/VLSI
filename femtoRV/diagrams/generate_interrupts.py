#!/usr/bin/env python3
"""Lógica de interrupciones del RTL actual, con trazado fijo y señales reales."""
from pathlib import Path
import subprocess
from reportlab.graphics.shapes import Drawing, Rect, Line, String, Polygon, Path as ShapePath, Circle
from reportlab.graphics import renderPDF, renderSVG
from reportlab.lib.colors import HexColor, white

ROOT=Path(__file__).resolve().parent/'estudio'
W,H=3000,2300
BLUE='#2d577f'; GREEN='#278266'; ORANGE='#aa6224'

class Diagram:
    def __init__(self,title):
        self.d=Drawing(W,H)
        self.d.add(Rect(0,0,W,H,fillColor=white,strokeColor=None))
        self.t(55,55,title,32,bold=True)
        self.t(55,95,'Fuente: OpenLane/src/femtorv32_quark_un_irq.v | ADDR_WIDTH=24 | puertos y redes del código actual',21)
    def t(self,x,y,s,size=18,color='#1c3042',anchor='start',bold=False):
        self.d.add(String(x,H-y,s,fontName='Helvetica-Bold' if bold else 'Helvetica',fontSize=size,fillColor=HexColor(color),textAnchor=anchor))
    def line(self,a,b,color=BLUE,width=2):
        self.d.add(Line(a[0],H-a[1],b[0],H-b[1],strokeColor=HexColor(color),strokeWidth=width))
    def wire(self,pts,label='',at=None,color=BLUE,width=2):
        for a,b in zip(pts,pts[1:]):self.line(a,b,color,width)
        (px,py),(x,y)=pts[-2:];dx=x-px;dy=y-py;n=(dx*dx+dy*dy)**.5;u,v=dx/n,dy/n
        self.d.add(Polygon([x,H-y,x-12*u+5*v,H-(y-12*v-5*u),x-12*u-5*v,H-(y-12*v+5*u)],fillColor=HexColor(color),strokeColor=None))
        if label:
            lx,ly=at or ((pts[0][0]+pts[1][0])/2,pts[0][1]-14)
            self.t(lx,ly,label,18,color,'middle')
    def dot(self,x,y):
        self.d.add(Circle(x,H-y,5,fillColor=HexColor(BLUE),strokeColor=None))
    def box(self,x,y,w,h,title,detail='',fill='#eaf2fc'):
        self.d.add(Rect(x,H-y-h,w,h,fillColor=HexColor(fill),strokeColor=HexColor(BLUE),strokeWidth=2))
        self.t(x+w/2,y+35,title,22,anchor='middle',bold=True)
        if detail:self.t(x+w/2,y+65,detail,17,anchor='middle')
    def gate(self,x,y,kind):
        # 140 × 100; input/output endpoints y, y +/- 25.
        p=ShapePath(fillColor=HexColor('#fff0da'),strokeColor=HexColor(ORANGE),strokeWidth=2)
        if kind=='AND':
            p.moveTo(x,H-(y-50));p.lineTo(x+65,H-(y-50));p.curveTo(x+165,H-(y-50),x+165,H-(y+50),x+65,H-(y+50));p.lineTo(x,H-(y+50));p.closePath()
        else:
            p.moveTo(x,H-(y-50));p.curveTo(x+65,H-(y-50),x+115,H-(y-30),x+140,H-y);p.curveTo(x+115,H-(y+30),x+65,H-(y+50),x,H-(y+50));p.curveTo(x+32,H-(y+15),x+32,H-(y-15),x,H-(y-50));p.closePath()
        self.d.add(p);self.t(x+72,y+7,'&' if kind=='AND' else 'OR',22,anchor='middle',bold=True)
    def inv(self,x,y):
        self.d.add(Polygon([x,H-(y-28),x,H-(y+28),x+48,H-y],fillColor=HexColor('#fff0da'),strokeColor=HexColor(ORANGE),strokeWidth=2))
        self.d.add(Circle(x+54,H-y,6,fillColor=white,strokeColor=HexColor(ORANGE),strokeWidth=2))
    def mux(self,x,y,h=200):
        self.d.add(Polygon([x,H-y,x+130,H-(y+40),x+130,H-(y+h-40),x,H-(y+h)],fillColor=HexColor('#fff0da'),strokeColor=HexColor(ORANGE),strokeWidth=2))
        self.t(x+62,y+h/2,'MUX',22,anchor='middle',bold=True)
    def save(self,name):
        for fmt,mod in [('svg',renderSVG),('pdf',renderPDF)]:mod.drawToFile(self.d,str(ROOT/(name+'.'+fmt)))
        subprocess.run(['pdftoppm','-scale-to','3000','-singlefile','-png',str(ROOT/(name+'.pdf')),str(ROOT/name)],check=True)


s=Diagram('08 · Interrupciones dentro de FemtoRV32: captura, aceptación y cambio de PC')
s.t(55,160,'A. Captura de la petición y generación de interrupt / interrupt_accepted',25,bold=True)
# Petición retenida: D = request | (Q & !accepted).
s.gate(450,500,'AND')
s.gate(740,300,'OR')
s.box(1050,220,400,160,'interrupt_request_sticky','Registro de 1 bit · posedge clk')
s.t(1065,310,'D',20);s.t(1435,310,'Q',20,anchor='end')
s.wire([(65,275),(758,275)],'interrupt_request (1 bit)',at=(350,255))
s.wire([(590,500),(650,500),(650,325),(758,325)],'1 bit',at=(650,450))
s.wire([(880,300),(1050,300)],'1 bit')
s.wire([(1450,300),(1540,300),(1540,200),(1800,200),(1800,275),(1850,275)],'interrupt_request_sticky (1 bit)',at=(1650,180))
s.dot(1540,300)
s.wire([(1540,300),(1540,700),(350,700),(350,525),(450,525)],'interrupt_request_sticky (1 bit)',at=(950,680))
s.t(70,475,'interrupt_accepted (1 bit)',18)
s.wire([(70,500),(170,500)])
s.inv(170,500)
s.wire([(230,500),(340,500),(340,475),(450,475)],'!interrupt_accepted',at=(330,450))
s.t(65,770,'D = interrupt_request | (interrupt_request_sticky & ~interrupt_accepted)',21,bold=True)
s.t(65,810,'La petición pendiente se conserva hasta aceptarla; si request sigue en 1, permanece pendiente.',19)

# Condición de permiso.
s.box(1100,420,350,120,'mstatus','1 bit interno: MIE')
s.wire([(1050,600),(1250,600),(1250,540)],'CSR_write[3] (1 bit)',at=(1190,625))
s.t(1050,660,'EN: EXECUTE & isCSRwrite & sel_mstatus',17)
s.wire([(1450,480),(1630,480),(1630,300),(1850,300)],'mstatus (1 bit)',at=(1635,460))
s.box(1100,870,350,120,'mcause','1 bit: interrupción en atención')
s.wire([(1450,930),(1610,930),(1610,590),(1700,590)],'mcause (1 bit)',at=(1610,895))
s.inv(1700,590)
s.wire([(1760,590),(1810,590),(1810,325),(1850,325)],'~mcause (1 bit)',at=(1785,560))
s.gate(1850,300,'AND')
s.wire([(1990,300),(2280,300)],'interrupt (1 bit)',at=(2130,278))
s.gate(2280,325,'AND')
s.box(1910,680,430,140,'Comparador combinacional','state[3:0] == EXECUTE (4\'b0100)',fill='#e8f5ee')
s.wire([(1940,620),(1940,680)],'state[3:0] (4 bits)',at=(2025,600))
s.wire([(2340,750),(2480,750),(2480,540),(2180,540),(2180,350),(2280,350)],'state == EXECUTE (1 bit)',at=(2370,520),color=GREEN)
s.wire([(2420,325),(2840,325)],'interrupt_accepted (1 bit)',at=(2630,303))
s.t(2440,365,'Misma red que el inversor de la izquierda',17)
s.t(1840,890,'interrupt = sticky & mstatus & ~mcause',22,bold=True)
s.t(1840,935,'interrupt_accepted = interrupt & (state == EXECUTE)',20)
s.t(1840,975,'accepted no sale de la CPU: realimenta la captura.',19)

# Datapath de PC: señales nombradas mantienen la conexión con la parte A.
s.line((55,1040),(2945,1040),'#c6d2de')
s.t(55,1090,'B. Entrada a la rutina y retorno: registros y multiplexores de dirección',25,bold=True)
s.box(90,1190,500,160,'mtvec[23:0]','Dirección de la rutina · CSR 0x305')
s.t(65,1150,'CSR_write[23:0] -> D; escritura cuando EXECUTE & isCSRwrite & sel_mtvec',18)
s.box(90,1480,500,160,'mepc[23:0]','Retorno guardado al aceptar interrupción')
s.t(70,1680,'D = PC_new[23:0]; habilitación = interrupt_accepted',19)
s.mux(1100,1390,300)
s.wire([(590,1560),(1100,1560)],'mepc[23:0] (24 bits)',at=(830,1540),width=3)
s.t(1115,1565,'RET',15)
s.wire([(700,1630),(1100,1630)],'PCplus4[23:0] (24 bits)',at=(870,1610),width=3)
s.t(1115,1635,'SEQ',15)
s.wire([(700,1445),(1100,1445)],'{aluPlus[23:1], 1\'b0} (24 bits)',at=(870,1425),width=3)
s.wire([(700,1500),(1100,1500)],'PCplusImm[23:0] (24 bits)',at=(870,1480),width=3)
s.t(1245,1460,'Prioridad: isJALR > jumpToPCplusImm',18)
s.t(1245,1490,'> interrupt_return > PCplus4',18)
s.wire([(1230,1540),(1780,1540)],'PC_new[23:0] (24 bits)',at=(1490,1520),width=3)
s.dot(1660,1540)
s.wire([(1660,1540),(1660,1780),(340,1780),(340,1640)],'PC_new[23:0] (24 bits)',at=(1050,1760),width=3)
s.mux(1780,1240,360)
s.wire([(590,1270),(1780,1270)],'mtvec[23:0] (24 bits)',at=(1150,1250),width=3)
s.t(1795,1280,'1',17);s.t(1795,1550,'0',17)
s.wire([(1845,1160),(1845,1260)],'interrupt (1 bit)',at=(1950,1175),color=GREEN)
s.wire([(1910,1420),(2260,1420)],'24 bits',at=(2080,1400),width=3)
s.box(2260,1320,550,230,'PC[23:0]','Registro · posedge clk')
s.t(2280,1450,'D',20);s.t(2790,1450,'Q',20,anchor='end')
s.t(2280,1500,'Actualiza únicamente en EXECUTE',20)
s.wire([(2810,1420),(2940,1420)],'PC[23:0]',at=(2870,1400),width=3)

s.box(1940,1790,870,180,'Actualización de mcause','En el flanco de EXECUTE',fill='#fff0da')
s.t(1965,1900,'interrupt = 1: mcause <- 1',21)
s.t(1965,1940,'si no, interrupt_return = 1: mcause <- 0',21)
s.gate(800,1920,'AND')
s.wire([(90,1895),(800,1895)],'isSYSTEM (1 bit)',at=(400,1875))
s.wire([(90,1945),(800,1945)],'funct3Is[0] (1 bit)',at=(400,1925))
s.wire([(940,1920),(1520,1920)],'interrupt_return (1 bit)',at=(1240,1900))
s.wire([(1520,1920),(1730,1920),(1730,1810),(1165,1810),(1165,1670)],color=GREEN)
s.t(1000,1970,'Esta red selecciona mepc en PC_new y puede limpiar mcause.',18)
s.t(65,2070,'RELOJ Y RESET: registros en flanco positivo de clk; reset es síncrono y activo en 0.',21,bold=True)
s.t(65,2110,'reset=0: sticky=0, mstatus=0, mtvec=0, mepc=0, mcause=0 y PC=RESET_ADDR[23:0].',21)
s.t(65,2150,'Etiquetas iguales = misma red. No se duplican físicamente registros ni señales. Bloques MUX = lógica del RTL.',19)
s.t(65,2190,'El código detecta interrupt_return con isSYSTEM & funct3Is[0]; no comprueba el opcode completo de MRET.',19,ORANGE)
s.t(65,2230,'En femto.v la entrada interrupt_request está sin conectar. Este plano muestra la lógica disponible DENTRO de la CPU.',19,ORANGE)
s.save('08_interrupciones_cpu')

print('Generado estudio/08_interrupciones_cpu en SVG, PDF y PNG.')
