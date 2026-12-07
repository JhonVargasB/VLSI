#!/usr/bin/env python3
"""Genera mapas RTL de lectura del código; requiere Graphviz (dot)."""
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def diagram(name, title, nodes, edges, note):
    q = lambda s: json.dumps(s, ensure_ascii=False)
    lines = ['digraph G {',
             'graph [rankdir=LR, bgcolor="white", pad=0.4, nodesep=0.5, ranksep=1.2, fontname="DejaVu Sans", fontsize=20, labelloc=t, label=' + q(title) + '];',
             'node [shape=box, style="rounded,filled", fillcolor="#eaf2ff", color="#3b6087", fontname="DejaVu Sans", fontsize=12, margin="0.18,0.13"];',
             'edge [fontname="DejaVu Sans", fontsize=10, color="#35536c", arrowsize=0.8];']
    for key, label in nodes.items():
        lines.append(f'{key} [label={q(label)}];')
    for src, dst, label in edges:
        lines.append(f'{src} -> {dst} [label={q(label)}];')
    lines.append('note [shape=note, fillcolor="#fff3ce", label=' + q(note) + '];')
    lines.append('}')
    dot = ROOT / (name + '.dot')
    dot.write_text('\n'.join(lines) + '\n')
    for fmt in ('svg', 'pdf', 'png'):
        subprocess.run(['dot', '-T' + fmt, str(dot), '-o', str(ROOT / (name + '.' + fmt))], check=True)


diagram('01_sistema_actual', 'FemtoRV · conexiones actuales de OpenLane/src/femto.v', {
    'cpu': 'CPU : FemtoRV32\nmem_addr[31:0] · bus de direcciones\nmem_wmask[3:0] · máscara por byte',
    'addr': 'Distribución de direcciones\n(conexiones, no registro adicional)',
    'dec': 'Decodificador combinacional\ncase (mem_address[31:16])\n0000 → cs[0]; 0001 → cs[6]\n0040 → cs[5]; default → cs[0]',
    'req': 'Solicitudes y datos\nrd = mem_rstrb\nwr = |mem_wmask',
    'flash': 'mapped_spi_flash : MappedSPIFlash\nword_address[19:0]\nrstrb, reset, clk [1 bit]\nrdata[31:0], rbusy [1 bit]',
    'ram': 'mapped_spi_ram : MappedSPIRAM\nword_address[19:0], wdata[31:0]\nrd, wr, reset, clk [1 bit]\nrdata[31:0], rbusy, wbusy [1 bit]',
    'uart': 'per_uart : peripheral_uart\naddr[4:0], d_in[7:0]\ncs, wr, rst, clk [1 bit]\nd_out[31:0]\nclk_freq=27000000; baud=115200',
    'mux': 'MUX combinacional de lectura\ncase (cs[6:0])\ncs[6] → dpram_dout\ncs[5] → uart_dout\ncs[0] → RAM_rdata',
    'busy': 'OR combinacional\nmapped_spi_flash_rbusy | spi_ram_rbusy',
    'fext': 'Memoria Flash SPI EXTERNA\n(no es la SDRAM de la placa)',
    'rext': 'Memoria RAM SPI EXTERNA\n(no es la SDRAM de la placa)',
    'pins': 'Pines externos de UART / LED',
    'global': 'Entradas globales\nclk [1 bit]\nresetn [1 bit, activo en 0]',
    'irq': 'interrupt_request [1 bit]\nSIN CONECTAR en esta instancia',
}, [
    ('cpu','addr','mem_addr[31:0] → mem_address[31:0]'),
    ('addr','dec','mem_address[31:16] (16 bits)'),
    ('addr','flash','mem_address[21:2] (20 bits) → word_address'),
    ('addr','ram','mem_address[21:2] (20 bits) → word_address'),
    ('addr','uart','mem_address[4:0] (5 bits) → addr'),
    ('cpu','req','mem_rstrb [1]\nmem_wmask[3:0] (4 bits)\nmem_wdata[31:0] (32 bits)'),
    ('dec','flash','cs[0] & rd → rstrb [1]'),
    ('dec','ram','cs[6] & rd → rd [1]\ncs[6] & wr → wr [1]'),
    ('dec','uart','cs[5] → cs [1]'),
    ('req','flash','rd [1] hacia la compuerta de rstrb'),
    ('req','ram','rd, wr [1 cada una], mem_wdata[31:0] → wdata'),
    ('req','uart','wr [1]; mem_wdata[7:0] → d_in (8 bits)'),
    ('flash','mux','rdata → RAM_rdata[31:0] (32 bits)'),
    ('ram','mux','rdata → dpram_dout[31:0] (32 bits)'),
    ('uart','mux','d_out → uart_dout[31:0] (32 bits)'),
    ('dec','mux','cs[6:0] (7 bits)'),
    ('mux','cpu','mem_rdata[31:0] (32 bits)'),
    ('flash','busy','rbusy → mapped_spi_flash_rbusy [1]'),
    ('ram','busy','rbusy → spi_ram_rbusy [1]'),
    ('busy','cpu','mem_rbusy [1]'),
    ('ram','cpu','wbusy → spi_ram_wbusy → mem_wbusy [1]'),
    ('flash','fext','CLK → spi_clk [1]\nCS_N → spi_cs_n [1]\nMOSI → spi_mosi [1]'),
    ('fext','flash','spi_miso → MISO [1]'),
    ('ram','rext','CLK → spi_clk_ram [1]\nCS_N → spi_cs_n_ram [1]\nMOSI → spi_mosi_ram [1]'),
    ('rext','ram','spi_miso_ram → MISO [1]'),
    ('uart','pins','uart_tx → TXD [1]\nledout → LEDS [1]'),
    ('pins','uart','RXD → uart_rx [1]'),
    ('global','cpu','clk → clk; resetn → reset'),
    ('global','flash','clk → clk; resetn → reset'),
    ('global','ram','clk → clk; resetn → reset'),
    ('global','uart','clk → clk; !resetn → rst (activo en 1)'),
    ('irq','cpu','Puerto declarado; no hay cable en femto.v'),
], 'Fuente: OpenLane/src/femto.v y módulos instanciados. [1] = 1 bit.\nMapa de conexiones RTL, no netlist de síntesis.\nBRAM y multiplicador están comentados: NO están activos.\nLos nodos distribución/solicitudes agrupan cables para facilitar la lectura.\nLas memorias externas dibujadas son las esperadas por el código, no las de la placa Cyclone IV.')

diagram('02_cpu_interno', 'FemtoRV32 · ruta de datos y control · ADDR_WIDTH=24', {
    'busin': 'Entradas de memoria\nmem_rdata[31:0]\nmem_rbusy, mem_wbusy [1 cada una]',
    'instr': 'Registro instr[31:2]\n30 bits almacenados',
    'decode': 'Decodificación combinacional\nrdId[4:0], funct3Is[7:0]\nIimm, Simm, Bimm, Uimm, Jimm [31:0]\nisLoad/isStore/isALU/… [1 cada una]',
    'rf': 'registerFile[31:0]\n32 registros × 32 bits\nx0 se escribe a cero cada ciclo',
    'ops': 'Registros rs1[31:0], rs2[31:0]',
    'alu': 'ALU y desplazador\naluIn1[31:0], aluIn2[31:0]\naluReg[31:0], aluShamt[4:0]\naluPlus[31:0], aluMinus[32:0]\naluOut[31:0], predicate [1]',
    'ls': 'Lógica LOAD / STORE\nloadstore_addr[23:0]\nLOAD_byte[7:0], LOAD_halfword[15:0]\nLOAD_data[31:0], STORE_wmask[3:0]',
    'pc': 'PC[23:0]\nPCplus4[23:0], PCplusImm[23:0]\nPC_new[23:0]',
    'wb': 'Selección combinacional\nwriteBackData[31:0]',
    'fsm': 'FSM: state[3:0]\nFETCH_INSTR = 0001\nWAIT_INSTR = 0010\nEXECUTE = 0100\nWAIT_ALU_OR_MEM = 1000',
    'irq': 'CSRs y control de interrupciones\nmtvec[23:0], mepc[23:0]\nmstatus, mcause [1 cada uno]\ncycles[63:0]\nCSR_read[31:0], CSR_write[31:0]',
    'extirq': 'interrupt_request [1]\nPuerto de entrada de la CPU',
    'addr': 'Selección de dirección\nFETCH/WAIT_INSTR: PC\notros estados: loadstore_addr\nextensión a 32 bits',
    'out': 'Salidas de memoria\nmem_addr[31:0], mem_wdata[31:0]\nmem_rstrb [1], mem_wmask[3:0]',
    'global': 'clk [1]: flanco positivo\nreset [1]: activo en 0',
}, [
    ('busin','instr','mem_rdata[31:2] (30 bits)\ncaptura en WAIT_INSTR si !mem_rbusy'),
    ('instr','decode','instr[31:2] (30 bits)'),
    ('busin','rf','mem_rdata[19:15], [24:20]\níndices de lectura de 5 bits'),
    ('rf','ops','registerFile[índice] (32 bits cada lectura)\ncaptura en WAIT_INSTR si !mem_rbusy'),
    ('ops','alu','rs1[31:0], rs2[31:0]'),
    ('decode','alu','Iimm[31:0], funct3Is[7:0]\nisALUreg, isBranch, instr[30] [1]'),
    ('ops','ls','rs1[23:0], rs2[31:0]'),
    ('decode','ls','Iimm/Simm[31:0], instr[5], instr[14:12]'),
    ('busin','ls','mem_rdata[31:0]'),
    ('decode','pc','Bimm/Uimm/Jimm[23:0]\nisJALR, jumpToPCplusImm, interrupt_return [1]'),
    ('alu','pc','aluPlus[23:1] (23 bits); predicate [1]'),
    ('pc','wb','PCplus4[23:0], PCplusImm[23:0]\nextensión a 32 bits'),
    ('alu','wb','aluOut[31:0]'),
    ('ls','wb','LOAD_data[31:0]'),
    ('decode','wb','Uimm[31:0]; isSYSTEM/isLUI/isALU/… [1]'),
    ('irq','wb','CSR_read[31:0]'),
    ('wb','rf','writeBackData[31:0]'),
    ('decode','rf','rdId[4:0] (5 bits)'),
    ('fsm','rf','writeBack [1] (escritura si rdId != 0)'),
    ('busin','fsm','mem_rbusy, mem_wbusy [1 cada una]'),
    ('alu','fsm','aluBusy [1]'),
    ('decode','fsm','needToWait [1] = isLoad | isStore | (isALU & funct3IsShift)'),
    ('fsm','alu','aluWr [1]'),
    ('fsm','pc','state[3:0]: actualización en EXECUTE'),
    ('pc','addr','PC[23:0]'),
    ('ls','addr','loadstore_addr[23:0]'),
    ('fsm','addr','state[3:0]'),
    ('addr','out','mem_addr[31:0]'),
    ('ls','out','mem_wdata[31:0]; STORE_wmask[3:0]'),
    ('fsm','out','mem_rstrb [1]; mem_wmask[3:0] registrado'),
    ('extirq','irq','interrupt_request [1]'),
    ('decode','irq','instr[31:20], instr[19:12]; isSYSTEM [1]'),
    ('ops','irq','rs1[31:0]'),
    ('pc','irq','PC_new[23:0] → mepc al aceptar interrupción'),
    ('irq','pc','interrupt [1]; mtvec[23:0], mepc[23:0]'),
    ('fsm','irq','state[3:0] (aceptación/escritura en EXECUTE)'),
], 'Fuente: OpenLane/src/femtorv32_quark_un_irq.v.\nBloques funcionales dentro de UN módulo; no son submódulos separados.\nSe muestran conexiones principales: no cada compuerta ni cada señal de decodificación.\nclk/reset aplican a los registros y FSM; se agrupan sin repetir flechas.\nPC, mtvec y mepc tienen 24 bits con el parámetro actual; instr almacena 30 bits.')

diagram('03_uart', 'UART · registros mapeados y motor serie', {
    'soc': 'Conexiones de femto.v\ncs[5], wr, mem_address[4:0]\nmem_wdata[7:0]\nclk; rst = !resetn',
    'sel': 'per_uart : peripheral_uart\nDecodificador de registro\naddr[4:0] + cs [1] → s[1:0]\n0x08: s=01; 0x10: s=10',
    'regs': 'Registros del periférico\nd_in_uart[7:0]\nuart_ctrl[7:0]\nescritura en posedge clk',
    'engine': 'uart0 : uart\nMotor TX/RX serie\nfreq_hz = clk_freq = 27000000\nbaud = 115200',
    'read': 'MUX combinacional d_out[31:0]\n0x08: {24 bits cero, rx_data[7:0]}\n0x10: bit 9 tx_busy, 8 rx_avail, 7 rx_error\nresto de bits = 0',
    'out': 'Salida hacia MUX del SoC\nuart_dout[31:0]',
    'pins': 'Exterior\nTXD [1], RXD [1], LEDS [1]',
}, [
    ('soc','sel','addr[4:0] (5 bits); cs [1]'),
    ('soc','regs','d_in[7:0] (8 bits); wr [1]; clk/rst [1]'),
    ('sel','regs','s[1:0] (2 bits)\ns[0]&wr: d_in_uart ← d_in\ns[1]&wr: uart_ctrl ← d_in'),
    ('regs','engine','d_in_uart[7:0] → tx_data[7:0]\nuart_ctrl[3] → tx_wr [1]\nuart_ctrl[0] → rx_ack [1]'),
    ('soc','engine','clk → clk [1]; rst → reset [1]'),
    ('engine','read','rx_data[7:0] (8 bits)\ntx_busy, rx_avail, rx_error [1 cada una]'),
    ('sel','read','s[1:0] (2 bits)'),
    ('read','out','d_out[31:0] → uart_dout[31:0]'),
    ('engine','pins','uart_txd → uart_tx → TXD [1]'),
    ('pins','engine','RXD → uart_rx → uart_rxd [1]'),
    ('regs','pins','uart_ctrl[2] → ledout → LEDS [1]\nledout es registrado'),
], 'Fuentes: OpenLane/src/perip_uart.v y uart.v.\nDirecciones CPU: datos 0x00400008; control/estado 0x00400010.\nEl periférico no tiene puertos rbusy/wbusy ni salida de interrupción.\ntx_busy es un bit de estado leído por software, NO mem_wbusy.\nEl bloque ledout recibe uart_ctrl[2] en el siguiente flanco positivo.')

print('Generados 3 diagramas en SVG, PDF, PNG y DOT en', ROOT)
