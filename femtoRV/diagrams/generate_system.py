#!/usr/bin/env python3
"""Vista de sistema completa; layout fijo y enlaces por nombres de red."""
from pathlib import Path
import subprocess
from reportlab.graphics.shapes import Drawing, Rect, Line, String, Polygon, Path as Curve
from reportlab.graphics import renderPDF, renderSVG
from reportlab.lib.colors import HexColor, white

ROOT=Path(__file__).resolve().parent/'estudio'
W,H=3200,2380
d=Drawing(W,H)
d.add(Rect(0,0,W,H,fillColor=white,strokeColor=None))
BLUE='#285785'; GREEN='#247556'; ORANGE='#ad601e'

def text(x,y,t,size=18,color='#182c3c',anchor='start',bold=False):
    d.add(String(x,H-y,t,fontName='Helvetica-Bold' if bold else 'Helvetica',fontSize=size,fillColor=HexColor(color),textAnchor=anchor))

def line(x,y,xx,yy,color=BLUE,width=2):
    d.add(Line(x,H-y,xx,H-yy,strokeColor=HexColor(color),strokeWidth=width))

def arrow(points,label='',color=BLUE,width=2,at=None):
    for a,b in zip(points,points[1:]):line(*a,*b,color,width)
    (px,py),(x,y)=points[-2:];dx=x-px;dy=y-py;n=(dx*dx+dy*dy)**.5;ux=dx/n;uy=dy/n
    d.add(Polygon([x,H-y,x-12*ux+5*uy,H-(y-12*uy-5*ux),x-12*ux-5*uy,H-(y-12*uy+5*ux)],fillColor=HexColor(color),strokeColor=None))
    if label:
        lx,ly=at or ((points[0][0]+points[1][0])/2,points[0][1]-12)
        text(lx,ly,label,17,color,'middle')

def box(x,y,w,h,title,subtitle='',fill='#edf4fc'):
    d.add(Rect(x,H-y-h,w,h,strokeColor=HexColor(BLUE),strokeWidth=2,fillColor=HexColor(fill)))
    text(x+w/2,y+35,title,23,anchor='middle',bold=True)
    if subtitle:text(x+w/2,y+65,subtitle,17,anchor='middle')
    line(x,y+85,x+w,y+85,'#bccbd9')

def inp(y,port,net,bits=1,color=BLUE):
    text(1315,y+6,port,19)
    arrow([(900,y),(1300,y)],net+f' ({bits} '+('bit)' if bits==1 else 'bits)'),color)

def out(y,port,net,bits=1):
    text(1785,y+6,port,19,anchor='end')
    arrow([(1800,y),(2200,y)],net+f' ({bits} '+('bit)' if bits==1 else 'bits)'))

text(65,55,'FemtoRV · conexiones de TODO el sistema actual',34,bold=True)
text(65,95,'Puertos dentro de los bloques · nombres de red y anchos sobre las flechas · fuente: OpenLane/src/femto.v',21)
text(65,130,'Los extremos con el MISMO nombre de red están unidos eléctricamente; se usan etiquetas de red para evitar cruces.',20,GREEN)
text(65,165,'Los dos recuadros CPU muestran lados de UNA MISMA instancia. Los bloques SPI representan los dispositivos esperados por el RTL.',19)

# CPU: solicitudes a la izquierda, respuesta a la derecha, una sola instancia lógica.
box(60,300,450,460,'CPU · FemtoRV32','SALIDAS de la instancia CPU')
cpu_outputs=[(425,'mem_addr','mem_address[31:0]',32),(510,'mem_wdata','mem_wdata[31:0]',32),(595,'mem_rstrb','mem_rstrb = rd',1),(680,'mem_wmask','mem_wmask[3:0]',4)]
for y,port,net,bits in cpu_outputs:
    text(495,y+6,port,20,anchor='end')
    arrow([(510,y),(870,y)],net+f' ({bits} bits)' if bits>1 else net+' (1 bit)')

box(60,820,650,360,'DECODIFICADOR','Lógica combinacional dentro de femto.v',fill='#e8f5ee')
arrow([(75,965),(370,965)],'mem_address[31:16] (16 bits)',GREEN)
text(80,1020,"16'h0000 / default  ->  cs = 7'b0000001",21)
text(80,1070,"16'h0001  ->  cs = 7'b1000000",21)
text(80,1120,"16'h0040  ->  cs = 7'b0100000",21)
arrow([(710,920),(865,920)],'cs[6:0] (7 bits)',GREEN,at=(790,900))

box(60,1240,650,265,'HABILITACIÓN','Operadores combinacionales reales',fill='#fff1dd')
text(85,1355,'rd = mem_rstrb                 wr = |mem_wmask',22)
text(85,1405,'Flash: rstrb = cs[0] & rd',21)
text(85,1445,'RAM: rd = cs[6] & rd; wr = cs[6] & wr',21)

box(60,1580,650,330,'RELOJ / RESET / INTERRUPCIÓN','Entradas del módulo femto',fill='#e8f5ee')
text(85,1700,'clk (1 bit) -> CPU y los tres controladores',22)
text(85,1750,'resetn (1 bit) -> CPU.reset y reset de SPI',22)
text(85,1800,'!resetn (1 bit) -> per_uart.rst',22)
text(85,1860,'CPU.interrupt_request: SIN CONECTAR',21,ORANGE)

# Controladores: todos los puertos reales, incluso reloj y reset.
box(1300,220,500,580,'MappedSPIFlash','mapped_spi_flash')
for args in [(350,'word_address','mem_address[21:2]',20),(425,'rstrb','cs[0] & rd',1),(500,'clk','clk',1),(575,'reset','resetn',1)]:inp(*args)
for args in [(350,'CLK','spi_clk',1),(425,'CS_N','spi_cs_n',1),(500,'MOSI','spi_mosi',1),(675,'rdata','RAM_rdata[31:0]',32),(750,'rbusy','mapped_spi_flash_rbusy',1)]:out(*args)
text(1785,581,'MISO',19,anchor='end')

box(1300,870,500,740,'MappedSPIRAM','mapped_spi_ram')
for args in [(1000,'word_address','mem_address[21:2]',20),(1075,'wdata','mem_wdata[31:0]',32),(1150,'rd','cs[6] & rd',1),(1225,'wr','cs[6] & wr',1),(1300,'clk','clk',1),(1375,'reset','resetn',1)]:inp(*args)
for args in [(1000,'CLK','spi_clk_ram',1),(1075,'CS_N','spi_cs_n_ram',1),(1150,'MOSI','spi_mosi_ram',1),(1450,'rdata','dpram_dout[31:0]',32),(1525,'rbusy','spi_ram_rbusy',1),(1580,'wbusy','spi_ram_wbusy',1)]:out(*args)
text(1785,1231,'MISO',19,anchor='end')

box(1300,1680,500,660,'peripheral_uart','per_uart · contiene uart0 : uart')
for args in [(1810,'addr','mem_address[4:0]',5),(1885,'d_in','mem_wdata[7:0]',8),(1960,'cs','cs[5]',1),(2035,'wr','wr',1),(2110,'clk','clk',1),(2185,'rst','!resetn',1)]:inp(*args)
for args in [(1810,'d_out','uart_dout[31:0]',32),(1885,'uart_tx','TXD',1),(2035,'ledout','LEDS',1)]:out(*args)
text(1785,1966,'uart_rx',19,anchor='end')

# Componentes físicos conectados: nombres de terminales funcionales genéricos.
box(2500,220,600,410,'FLASH SPI EXTERNA','Chip esperado por MappedSPIFlash',fill='#fff1dd')
box(2500,870,600,410,'RAM SPI EXTERNA','Chip esperado por MappedSPIRAM',fill='#fff1dd')
for base in (350,1000):
    for delta,port in [(0,'SCK'),(75,'CS_N'),(150,'Entrada de datos serie')]:
        arrow([(2200,base+delta),(2500,base+delta)])
        text(2515,base+delta+6,port,19)
    text(2515,base+225+6,'Salida de datos serie',19)
    arrow([(2500,base+225),(1800,base+225)],'spi_miso' + ('_ram' if base==1000 else '')+' (1 bit)',at=(2200,base+212))

# Retorno: multiplexor físico dibujado, OR y cable directo.
d.add(Polygon([2500,H-1350,2630,H-1410,2630,H-1710,2500,H-1770],fillColor=HexColor('#fff1dd'),strokeColor=HexColor(ORANGE),strokeWidth=2))
text(2560,1550,'MUX',24,anchor='middle',bold=True)
text(2560,1585,'32 bits',18,anchor='middle')
for y,net in [(1410,'RAM_rdata[31:0]'),(1500,'dpram_dout[31:0]'),(1590,'uart_dout[31:0]')]:
    arrow([(2100,y),(2500,y)],net+' (32 bits)',width=3)
arrow([(2200,1680),(2500,1680)],"32'h00000000 (32 bits)",width=3)
arrow([(2560,1815),(2560,1745)],'cs[6:0] (7 bits)',GREEN,at=(2705,1800))

box(2790,1350,350,450,'CPU · FemtoRV32','ENTRADAS de la misma CPU')
text(2805,1541,'mem_rdata',19)
text(2805,1666,'mem_rbusy',19)
text(2805,1751,'mem_wbusy',19)
arrow([(2630,1535),(2790,1535)],'mem_rdata[31:0]',width=3,at=(2710,1520))
text(2710,1570,'32 bits',15,anchor='middle')

# OR abajo y retorno vertical hacia el puerto; no se mezcla con el MUX.
p=Curve(fillColor=HexColor('#fff1dd'),strokeColor=HexColor(ORANGE),strokeWidth=2)
p.moveTo(2460,H-2120);p.curveTo(2510,H-2120,2570,H-2140,2600,H-2170);p.curveTo(2570,H-2200,2510,H-2220,2460,H-2220);p.curveTo(2485,H-2190,2485,H-2150,2460,H-2120);p.closePath();d.add(p)
text(2525,2177,'OR',21,anchor='middle',bold=True)
arrow([(2080,2140),(2473,2140)],'mapped_spi_flash_rbusy (1 bit)',ORANGE)
arrow([(2080,2200),(2473,2200)],'spi_ram_rbusy (1 bit)',ORANGE)
arrow([(2600,2170),(2740,2170),(2740,1660),(2790,1660)],color=ORANGE)
text(2770,2040,'OR de 1 bit',17,ORANGE)
arrow([(2080,2290),(2770,2290),(2770,1745),(2790,1745)],'spi_ram_wbusy (1 bit)',ORANGE,at=(2390,2275))

# UART física: pines disponibles en RTL y adaptación a placa, separada explícitamente.
box(2410,1860,730,190,'PINES EXTERNOS DE femto','UART y LED')
arrow([(2200,1885),(2410,1970)])
text(2425,1976,'TXD (1 bit): salida serie',18)
arrow([(2410,2005),(1800,1960)],'RXD (1 bit)',at=(2110,1980))
text(2425,2011,'RXD (1 bit): entrada serie',18)
arrow([(2200,2035),(2370,2035),(2370,2075),(3030,2075)],'LEDS (1 bit)',at=(2670,2062))
text(2960,2110,'Salida LED',17)

text(65,1990,'LECTURA DEL PLANO',23,bold=True)
for i,t in enumerate([
 '1. Sigue CPU -> dirección/datos/solicitud -> controlador.',
 '2. Una etiqueta repetida identifica el mismo cable, no otra señal.',
 '3. MUX: cs=0000001 Flash; 1000000 RAM; 0100000 UART.',
 '4. rbusy vuelve por OR; wbusy es una conexión directa.',
 '5. Señales verdes: selección; naranjas: espera; azules: datos/E/S.',
 '6. clk/reset se repiten con su nombre para evitar cables cruzados.',
 '7. Las láminas 01-07 amplían cada parte de este mismo sistema.',
 '8. BRAM y multiplicador están comentados: no están instanciados.',
 '9. MAX3232 en la placa: adaptación TXD/RXD, fuera del RTL actual.',
 '10. La RAM SPI dibujada NO es la SDRAM paralela de tu placa.',
]):text(65,2030+i*29,t,18)
text(65,2350,'Fuente contrastada con las instancias y expresiones reales de femto.v. Sin modificaciones del Verilog.',17,'#536273')

for fmt,renderer in [('svg',renderSVG),('pdf',renderPDF)]:
    renderer.drawToFile(d,str(ROOT/('00_sistema_completo.'+fmt)))
subprocess.run(['pdftoppm','-scale-to','3200','-singlefile','-png',str(ROOT/'00_sistema_completo.pdf'),str(ROOT/'00_sistema_completo')],check=True)
details=ROOT/'FemtoRV_conexiones_completas.pdf'
if details.exists():
    subprocess.run(['pdfunite',str(ROOT/'00_sistema_completo.pdf'),str(details),str(ROOT/'FemtoRV_sistema_y_detalles.pdf')],check=True)
print('Vista completa generada: estudio/00_sistema_completo.{svg,pdf,png}')
