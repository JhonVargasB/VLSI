#!/usr/bin/env python3
"""Láminas vectoriales de estudio, trazadas a mano para evitar cruces automáticos.

Fuentes: OpenLane/src/{femto,femtorv32_quark_un_irq,perip_uart,uart}.v.
Requiere reportlab y pdftoppm. No modifica el RTL.
"""
from pathlib import Path as FilePath
import subprocess
from reportlab.graphics.shapes import Drawing, Rect, Line, String, Polygon, Path, Circle
from reportlab.graphics import renderPDF, renderSVG
from reportlab.lib.colors import HexColor, white
from reportlab.pdfgen import canvas

ROOT = FilePath(__file__).resolve().parent / 'estudio'
ROOT.mkdir(exist_ok=True)
W, H = 1600, 1120
BLUE, GREEN, ORANGE = '#285785', '#21765c', '#ae6320'
PAGES = []


class Sheet:
    def __init__(self, name, title, subtitle):
        self.name = name
        self.d = Drawing(W, H)
        self.d.add(Rect(0, 0, W, H, fillColor=white, strokeColor=None))
        self.text(55, 48, title, 28, bold=True)
        self.text(55, 80, subtitle, 15, '#536273')
        self.line(55, 105, 1545, 105, '#cad5df')
        self.text(55, 1080, 'FemtoRV · RTL actual · no es todavía la adaptación a Cyclone IV · sin cambios en Verilog', 13, '#536273')

    def text(self, x, y, s, size=15, color='#182c3c', anchor='start', bold=False):
        self.d.add(String(x, H-y, s, fontName='Helvetica-Bold' if bold else 'Helvetica', fontSize=size, fillColor=HexColor(color), textAnchor=anchor))

    def line(self, x1, y1, x2, y2, color=BLUE, width=1.5):
        self.d.add(Line(x1, H-y1, x2, H-y2, strokeColor=HexColor(color), strokeWidth=width))

    def wire(self, pts, label=None, color=BLUE, width=2, labelpos=None):
        for a, b in zip(pts, pts[1:]):
            self.line(*a, *b, color, width)
        x, y = pts[-1]
        px, py = pts[-2]
        dx, dy = x-px, y-py
        n = (dx*dx+dy*dy)**.5
        ux, uy = dx/n, dy/n
        self.d.add(Polygon([x,H-y,x-11*ux+4*uy,H-(y-11*uy-4*ux),x-11*ux-4*uy,H-(y-11*uy+4*ux)], fillColor=HexColor(color), strokeColor=None))
        if label:
            lx, ly = labelpos or ((pts[0][0]+pts[1][0])/2, pts[0][1]-12)
            self.text(lx, ly, label, 13 if len(label)>48 else 16, color, 'middle')

    def box(self, x,y,w,h,title,subtitle='', fill='#edf4fc'):
        self.d.add(Rect(x,H-y-h,w,h,fillColor=HexColor(fill),strokeColor=HexColor(BLUE),strokeWidth=1.7))
        self.text(x+w/2,y+35,title,20,anchor='middle',bold=True)
        if subtitle: self.text(x+w/2,y+61,subtitle,14,anchor='middle')
        self.line(x,y+77,x+w,y+77,'#cad5df')

    def notes(self, lines, y=900):
        for i, text in enumerate(lines): self.text(65,y+i*27,text,16)

    def save(self):
        renderSVG.drawToFile(self.d, str(ROOT/(self.name+'.svg')))
        renderPDF.drawToFile(self.d, str(ROOT/(self.name+'.pdf')))
        subprocess.run(['pdftoppm','-scale-to','2200','-singlefile','-png',str(ROOT/(self.name+'.pdf')),str(ROOT/self.name)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
        PAGES.append(self)


def interface(name,title,subtitle,ins,outs,notes):
    s=Sheet(name,title,subtitle)
    # Puerto dentro del bloque; cable y ancho encima de la flecha; extremo debajo.
    n=max(len(ins),len(outs))
    top, step=245,58
    s.box(565,145,470,130+n*step,title.split(' · ')[-1])
    s.text(590,245-40,'ENTRADAS',14,GREEN,bold=True)
    s.text(1010,245-40,'SALIDAS',14,ORANGE,'end',True)
    for i,(port,net,bits,end) in enumerate(ins):
        y=top+i*step
        s.text(580,y+5,port,17)
        s.wire([(65,y),(565,y)],f'{net}  ({bits} bits)' if bits!=1 else f'{net}  (1 bit)',labelpos=(310,y-12))
        s.text(75,y+23,end,13,'#536273')
    for i,(port,net,bits,end) in enumerate(outs):
        y=top+i*step
        s.text(1020,y+5,port,17,anchor='end')
        s.wire([(1035,y),(1530,y)],f'{net}  ({bits} bits)' if bits!=1 else f'{net}  (1 bit)',labelpos=(1280,y-12))
        s.text(1045,y+23,end,13,'#536273')
    s.notes(notes,max(900,top+n*step+40))
    s.save()


interface('01_cpu','01 · Interfaz de la CPU · FemtoRV32','Instancia CPU · OpenLane/src/femto.v',[
 ('clk','clk',1,'Entrada de reloj del sistema'),
 ('reset','resetn',1,'Entrada de reset del sistema; activo en cero'),
 ('mem_rdata','mem_rdata[31:0]',32,'Desde el MUX de lectura; ver lámina 05'),
 ('mem_rbusy','mapped_spi_flash_rbusy | spi_ram_rbusy',1,'Expresión OR; ver lámina 05'),
 ('mem_wbusy','spi_ram_wbusy',1,'Conexión directa desde mapped_spi_ram.wbusy'),
], [
 ('mem_addr','mem_address[31:0]',32,'Hacia decodificador y direcciones Flash/RAM/UART'),
 ('mem_rstrb','mem_rstrb',1,'Alias rd; hacia compuertas de lectura; ver lámina 06'),
 ('mem_wdata','mem_wdata[31:0]',32,'Completo a RAM; bits [7:0] a UART'),
 ('mem_wmask','mem_wmask[3:0]',4,'Reducción OR: wr = |mem_wmask; ver lámina 06'),
], ['Puerto interrupt_request (entrada, 1 bit): SIN CONECTAR en la instancia actual de femto.v.',
    'No hay un cable mem_addr en femto.v: ese es el puerto; el cable se llama mem_address.',
    'Los índices y anchos se escriben sobre las flechas; dentro del bloque solo se nombran los puertos.'])

interface('02_flash','02 · Controlador de Flash · MappedSPIFlash','Instancia mapped_spi_flash · OpenLane/src/femto.v',[
 ('clk','clk',1,'Reloj del sistema'),('reset','resetn',1,'Reset activo en cero'),
 ('rstrb','cs[0] & rd',1,'Solicitud combinacional; ver lámina 06'),
 ('word_address','mem_address[21:2]',20,'Desde CPU.mem_addr; dirección expresada en palabras'),
 ('MISO','spi_miso',1,'Desde la salida serie de la Flash externa'),
],[
 ('rdata','RAM_rdata[31:0]',32,'Hacia el MUX de lectura; ver lámina 05'),
 ('rbusy','mapped_spi_flash_rbusy',1,'Hacia la OR y CPU.mem_rbusy; ver lámina 05'),
 ('CLK','spi_clk',1,'Hacia la entrada de reloj SCK de la Flash externa'),
 ('CS_N','spi_cs_n',1,'Hacia selección de Flash externa; activo en cero'),
 ('MOSI','spi_mosi',1,'Hacia la entrada serie de la Flash externa'),
], ['clk es entrada de reloj del sistema; CLK es salida de reloj SPI: son puertos distintos.',
    'El nombre RAM_rdata es el nombre real del cable, aunque procede de la Flash.',
    'La Flash externa es la esperada por el RTL; el acceso a la EPCS4 de la placa aún requiere adaptación.'])

interface('03_ram','03 · Controlador de RAM SPI · MappedSPIRAM','Instancia mapped_spi_ram · OpenLane/src/femto.v',[
 ('clk','clk',1,'Reloj del sistema'),('reset','resetn',1,'Reset activo en cero'),
 ('rd','cs[6] & rd',1,'Solicitud de lectura; ver lámina 06'),
 ('wr','cs[6] & wr',1,'Solicitud de escritura; ver lámina 06'),
 ('word_address','mem_address[21:2]',20,'Desde CPU.mem_addr'),
 ('wdata','mem_wdata[31:0]',32,'Desde CPU.mem_wdata'),
 ('MISO','spi_miso_ram',1,'Desde la salida serie de la RAM SPI externa'),
],[
 ('rdata','dpram_dout[31:0]',32,'Hacia el MUX de lectura; ver lámina 05'),
 ('rbusy','spi_ram_rbusy',1,'Hacia la OR y CPU.mem_rbusy'),
 ('wbusy','spi_ram_wbusy',1,'Directamente hacia CPU.mem_wbusy'),
 ('CLK','spi_clk_ram',1,'Hacia reloj SCK de la RAM SPI externa'),
 ('CS_N','spi_cs_n_ram',1,'Hacia selección de RAM SPI externa; activo en cero'),
 ('MOSI','spi_mosi_ram',1,'Hacia la entrada serie de la RAM SPI externa'),
], ['rd y wr dentro del bloque son puertos; rd y wr en las expresiones son cables de femto.v.',
    'No es un controlador SDRAM: no controla directamente la SDRAM paralela de tu placa.',
    'Los destinos externos se indican debajo de cada cable, sin confundirlos con nombres de puerto.'])

interface('04_uart','04 · Periférico UART · peripheral_uart','Instancia per_uart · clk_freq=27000000; baud=115200',[
 ('clk','clk',1,'Reloj del sistema'),('rst','!resetn',1,'Inversión combinacional; reset activo en uno'),
 ('d_in','mem_wdata[7:0]',8,'Desde CPU.mem_wdata, byte inferior'),
 ('cs','cs[5]',1,'Desde decodificador; ver lámina 06'),
 ('addr','mem_address[4:0]',5,'Desde CPU.mem_addr, desplazamiento de registro'),
 ('wr','wr',1,'Cable wr = |mem_wmask; ver lámina 06'),
 ('uart_rx','RXD',1,'Entrada externa de femto; lado lógico de recepción'),
],[
 ('d_out','uart_dout[31:0]',32,'Hacia el MUX de lectura; ver lámina 05'),
 ('uart_tx','TXD',1,'Salida externa de femto; lado lógico de transmisión'),
 ('ledout','LEDS',1,'Salida externa de femto; un LED lógico'),
], ['En tu placa: TXD hacia MAX3232.T1IN; MAX3232.R1OUT hacia RXD (adaptación propuesta).',
    'El MAX3232 está fuera de la FPGA. El motor uart0 : uart está dentro de peripheral_uart.',
    'Este periférico no tiene entradas rd ni salidas rbusy/wbusy; tx_busy se lee por software.'])

s=Sheet('05_mux_busy','05 · Retorno a la CPU: MUX, OR y cable directo','Lógica combinacional real de femto.v · no existe un módulo llamado RESPUESTA')
s.box(65,160,280,100,'Flash SPI','mapped_spi_flash')
s.box(65,310,280,100,'RAM SPI','mapped_spi_ram')
s.box(65,460,280,100,'UART','per_uart')
# MUX trapezoidal: ancho decreciente hacia su salida.
s.d.add(Polygon([900,H-150,1040,H-215,1040,H-515,900,H-580],fillColor=HexColor('#fff0d8'),strokeColor=HexColor(ORANGE),strokeWidth=2))
s.text(965,335,'MUX',24,anchor='middle',bold=True)
s.text(965,367,'32 bits',18,anchor='middle')
s.box(1250,170,295,680,'CPU','FemtoRV32')
s.text(1265,370,'mem_rdata',18)
s.text(1265,690,'mem_rbusy',18)
s.text(1265,815,'mem_wbusy',18)
for y,net in [(210,'RAM_rdata[31:0]'),(360,'dpram_dout[31:0]'),(510,'uart_dout[31:0]')]:
    s.wire([(345,y),(900,y)],net+'  (32 bits)',width=3)
s.wire([(1040,365),(1250,365)],'mem_rdata[31:0]',width=3,labelpos=(1145,350))
s.text(1150,395,'32 bits',14,anchor='middle')
s.wire([(700,550),(900,550)],"32'h00000000",width=3,labelpos=(790,530))
s.wire([(970,615),(970,560)],'cs[6:0] (7 bits)',GREEN,labelpos=(1075,610))
s.text(65,590,'Selección del MUX: 0000001 = Flash; 1000000 = RAM; 0100000 = UART; otro = cero.',14)
# OR separado; señales busy indicadas por su fuente para evitar cruces con los buses.
p=Path(fillColor=HexColor('#fff0d8'),strokeColor=HexColor(ORANGE),strokeWidth=2)
p.moveTo(900,H-640);p.curveTo(955,H-640,1010,H-655,1040,H-690);p.curveTo(1010,H-725,955,H-740,900,H-740);p.curveTo(925,H-708,925,H-672,900,H-640);p.closePath()
s.d.add(p)
s.text(965,697,'OR',19,anchor='middle',bold=True)
s.wire([(65,665),(914,665)],'mapped_spi_flash_rbusy (1 bit)',ORANGE,labelpos=(490,650))
s.text(70,687,'Desde mapped_spi_flash.rbusy',13)
s.wire([(65,715),(914,715)],'spi_ram_rbusy (1 bit)',ORANGE,labelpos=(490,700))
s.text(70,739,'Desde mapped_spi_ram.rbusy',13)
s.wire([(1040,690),(1250,690)],'OR (1 bit)',ORANGE)
s.wire([(65,810),(1250,810)],'spi_ram_wbusy (1 bit)',ORANGE,labelpos=(650,795))
s.text(70,837,'Desde mapped_spi_ram.wbusy: conexión directa, sin compuerta ni registro.',14)
s.notes(['La OR se conecta como expresión: .mem_rbusy(mapped_spi_flash_rbusy | spi_ram_rbusy).',
         'En femto.v no existe un cable llamado mem_rbusy: es el nombre del puerto de la CPU.',
         'MUX de lectura: case (cs). Estas tres rutas son las únicas que estaban agrupadas como RESPUESTA.'],930)
s.save()

s=Sheet('06_solicitudes','06 · Selección de dispositivo y habilitación de operaciones','Decodificador, reducción OR y compuertas AND · conexiones de femto.v')
s.box(70,150,400,185,'Decodificador','case (mem_address[31:16])')
s.text(90,250,"16'h0000 / default: cs = 0000001",16)
s.text(90,282,"16'h0001: cs = 1000000",16)
s.text(90,314,"16'h0040: cs = 0100000",16)
s.wire([(80,390),(470,390)],'mem_wmask[3:0] (4 bits)',labelpos=(275,375))
s.box(470,345,170,100,'OR de 4 bits','wr = |mem_wmask',fill='#fff0d8')
s.wire([(640,390),(1030,390)],'wr (1 bit)',labelpos=(820,375))
s.text(1040,395,'per_uart.wr',18)
s.wire([(70,500),(1450,500)],'mem_rstrb = rd (1 bit)',labelpos=(730,485))
s.text(80,527,'Origen: CPU.mem_rstrb. El alias rd no añade registros ni retardo de ciclos.',14)
for y,label,target in [(630,'cs[0] & rd','mapped_spi_flash.rstrb'),(750,'cs[6] & rd','mapped_spi_ram.rd'),(870,'cs[6] & wr','mapped_spi_ram.wr')]:
    s.wire([(75,y-18),(710,y-18)],label.split(' & ')[0]+' (1 bit)',GREEN,labelpos=(340,y-34))
    s.wire([(75,y+18),(710,y+18)],label.split(' & ')[1]+' (1 bit)',labelpos=(340,y+3))
    # Símbolo AND con lado de salida curvo.
    p=Path(fillColor=HexColor('#fff0d8'),strokeColor=HexColor(ORANGE),strokeWidth=2)
    p.moveTo(710,H-(y-40));p.lineTo(760,H-(y-40));p.curveTo(820,H-(y-40),820,H-(y+40),760,H-(y+40));p.lineTo(710,H-(y+40));p.closePath();s.d.add(p)
    s.text(750,y+6,'&',24,anchor='middle',bold=True)
    s.wire([(805,y),(1170,y)],label+' (1 bit)',labelpos=(985,y-13))
    s.text(1180,y+5,target,18)
s.notes(['cs[5] (1 bit) se conecta directamente a per_uart.cs; cs[6:0] (7 bits) selecciona el MUX de lectura.',
         'Las expresiones cs[n] & rd/wr no tienen un nombre de cable propio en el RTL.',
         'cs[1], cs[2], cs[3] y cs[4] no seleccionan periféricos activos en esta versión.'],960)
s.save()

interface('07_uart_motor','07 · Dentro del periférico UART · uart','Instancia per_uart.uart0 · OpenLane/src/perip_uart.v',[
 ('clk','clk',1,'Desde peripheral_uart.clk'),('reset','rst',1,'Desde peripheral_uart.rst; activo en uno'),
 ('uart_rxd','uart_rx',1,'Desde peripheral_uart.uart_rx; cable externo RXD'),
 ('tx_data','d_in_uart[7:0]',8,'Registro de datos escrito por la CPU'),
 ('tx_wr','uart_ctrl[3]',1,'Bit del registro de control: iniciar transmisión'),
 ('rx_ack','uart_ctrl[0]',1,'Bit del registro de control: reconocer recepción'),
],[
 ('uart_txd','uart_tx',1,'Hacia peripheral_uart.uart_tx; cable externo TXD'),
 ('rx_data','rx_data[7:0]',8,'Hacia d_out[7:0] al leer dirección 0x08'),
 ('rx_avail','rx_avail',1,'Hacia d_out[8] al leer dirección 0x10'),
 ('rx_error','rx_error',1,'Hacia d_out[7] al leer dirección 0x10'),
 ('tx_busy','tx_busy',1,'Hacia d_out[9] al leer dirección 0x10'),
], ['Datos: dirección CPU 0x00400008. Control/estado: dirección CPU 0x00400010.',
    'uart_ctrl[2] controla ledout, registrado por peripheral_uart; no pasa por el motor uart0.',
    'El motor serie se implementa en la FPGA. El MAX3232 adapta niveles eléctricos fuera de ella.'])

c=canvas.Canvas(str(ROOT/'FemtoRV_conexiones_completas.pdf'),pagesize=(W,H))
for page in PAGES:
    renderPDF.draw(page.d,c,0,0)
    c.showPage()
c.save()
print(f'{len(PAGES)} láminas SVG/PDF/PNG y un PDF conjunto generados en {ROOT}')
