`timescale 1ns/1ps
module bench_tb;
parameter START=0,FINISH=0,WAIT_START=0,WAIT_END=0,WORK_START=0,WORK_END=0,ISR=0,BODY=0,EXIT=0,IRQ_MODE=0;
reg clk_driver=0,resetn=0;
wire clk=clk_driver;always #22.222222 clk_driver=~clk_driver;
wire [31:0] addr,wd;wire [3:0] mask;wire read_strobe,tx,irq;
reg [31:0] rd;reg [7:0] code[0:4095];reg [31:0] ram[0:127];wire [31:0] ud;
wire uart_cs=addr[31:16]==16'h0040;
FemtoRV32 cpu(.clk(clk),.reset(resetn),.interrupt_request(irq),.mem_addr(addr),.mem_wdata(wd),.mem_wmask(mask),.mem_rstrb(read_strobe),.mem_rdata(rd),.mem_rbusy(1'b0),.mem_wbusy(1'b0));
peripheral_uart_rx_tx_irq #(.clk_freq(22500000)) uart(.clk(clk),.rst(!resetn),.d_in(wd[7:0]),.cs(uart_cs),.addr(addr[4:0]),.wr(mask[0]),.d_out(ud),.uart_rx(1'b1),.uart_tx(tx),.irq(irq),.ledout());
always @* if(uart_cs)rd=ud;else if(addr<4096)rd={code[{addr[11:2],2'b0}+3],code[{addr[11:2],2'b0}+2],code[{addr[11:2],2'b0}+1],code[{addr[11:2],2'b0}]};else rd=ram[addr[8:2]];
integer cycles=0,begin_cycle=0,wait_cycles=0,useful=0,useful_busy=0,irq_cycle=0,accept_cycle=0,body_cycle=0,exit_cycle=0,latency=0,entry_cycles=0,exit_cycles=0,wire_start=0,wire_cycles=0,busy_cycles=0,frame_start=0,finish_cycle=0,k;
reg previous_tx=1;reg active=0,previous_busy=0,irq_seen=0;integer chars=0,b;reg [7:0] char_data;reg [31:0] before_t0;
initial forever begin
 @(negedge tx);#(1000000000.0/115200/2);
 for(b=0;b<8;b=b+1)begin #(1000000000.0/115200);char_data[b]=tx;end
 #(1000000000.0/115200);if(tx!==1)$fatal(1,"Stop bit");
 if(chars<11)begin
  case(chars)
   0:if(char_data!=72)$fatal(1,"Hola");1:if(char_data!=111)$fatal(1,"Hola");2:if(char_data!=108)$fatal(1,"Hola");3:if(char_data!=97)$fatal(1,"Hola");4:if(char_data!=32)$fatal(1,"Hola");5:if(char_data!=109)$fatal(1,"Hola");6:if(char_data!=117)$fatal(1,"Hola");7:if(char_data!=110)$fatal(1,"Hola");8:if(char_data!=100)$fatal(1,"Hola");9:if(char_data!=111)$fatal(1,"Hola");10:if(char_data!=10)$fatal(1,"Hola");
  endcase
 end else if(char_data!=72)$fatal(1,"Measured frame must be H");
 chars=chars+1;
end
always @(posedge clk)begin
 cycles=cycles+1;
 if(resetn)begin
  if(!uart_cs && |mask && addr>=32'h20000)ram[addr[8:2]]<=wd;
  if(cpu.state==cpu.EXECUTE && cpu.PC==START)begin active=1;begin_cycle=cycles;end
  if(active)begin
   if(uart.tx_busy && !previous_busy)wire_start=cycles;
   if(previous_tx && !tx && frame_start==0)frame_start=cycles;
   if(!uart.tx_busy && previous_busy)begin busy_cycles=cycles-wire_start;wire_cycles=cycles-frame_start;end;
   if(irq && !irq_seen)begin irq_seen=1;irq_cycle=cycles;end
   if(cpu.interrupt_accepted)begin accept_cycle=cycles;latency=cycles-irq_cycle;before_t0=cpu.debug_t0;end
   if(cpu.PC>=WAIT_START && cpu.PC<WAIT_END && !cpu.mcause)wait_cycles=wait_cycles+1;
   if(cpu.state==cpu.EXECUTE)begin
    if(cpu.PC>=WORK_START && cpu.PC<WORK_END)begin useful=useful+1;if(uart.tx_busy)useful_busy=useful_busy+1;end
    if(cpu.PC==BODY)begin body_cycle=cycles;entry_cycles=cycles-accept_cycle;end
    if(cpu.PC==EXIT)exit_cycle=cycles;
    if(cpu.interrupt_return)begin exit_cycles=cycles-exit_cycle;if(cpu.debug_t0!==before_t0)$fatal(1,"ISR clobbered t0");end
    if(cpu.PC==FINISH)begin
     finish_cycle=cycles;
     if(cpu.mcause || uart.tx_busy || chars!=12 || useful!=96 || (IRQ_MODE && useful_busy!=96) || (!IRQ_MODE && useful_busy!=0))$fatal(1,"Concurrency/ISR/wire scoreboard chars=%0d useful=%0d busy=%0d",chars,useful,useful_busy);
    end
   end
   if(addr==32'h20000 && |mask)begin
    if(wd!=528)$fatal(1,"sum 1..32");
    $display("METRICS: mode=%0d cycles=%0d wait_cycles=%0d useful=%0d useful_busy=%0d latency=%0d entry=%0d exit=%0d wire_cycles=%0d busy_cycles=%0d",IRQ_MODE,finish_cycle-begin_cycle,wait_cycles,useful,useful_busy,latency,entry_cycles,exit_cycles,wire_cycles,busy_cycles);
    $display("PASS: same UART 115200/8N1, sum=528, Hola mundo + H, polling/IRQ workload");$finish;
   end
  end
  previous_busy=uart.tx_busy;previous_tx=tx;
 end
end
initial begin
 for(k=0;k<128;k=k+1)ram[k]=0;
 $readmemh("program.hex",code);repeat(5)@(negedge clk);resetn=1;
 if($test$plusargs("waves"))begin $dumpfile("uart.vcd");$dumpvars(0,bench_tb);end
end
initial begin #5000000;$fatal(1,"Benchmark timeout pc=%h",cpu.PC);end
endmodule
