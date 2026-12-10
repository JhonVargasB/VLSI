`timescale 1ns/1ps
module calculator_tb;
 parameter BLOCKS=59;
 parameter SPI_DIV=2;
 localparam real BIT_NS=1000000000.0/115200;
 reg clk=0,resetn=0,loader_resetn=0,rx=1;
 reg [3:0] switches=4'hf;
 always #10 clk=~clk;
 wire cs_n,ram_cs_n,sck,mosi,tx;
 wire runtime_cs,runtime_ram_cs,runtime_sck,runtime_mosi,runtime_tx;
 wire load_cs,load_ram_cs,load_sck,load_mosi,load_tx;
 wire runtime_selected=resetn;
 assign cs_n=runtime_selected ? runtime_cs:load_cs;
 assign ram_cs_n=runtime_selected ? runtime_ram_cs:load_ram_cs;
 assign sck=runtime_selected ? runtime_sck:load_sck;
 assign mosi=runtime_selected ? runtime_mosi:load_mosi;
 assign tx=runtime_selected ? runtime_tx:load_tx;
 flash_programmer_top #(.IMAGE_BLOCKS(BLOCKS),.HALF_DIV(1),.BOOT_CYCLES(100)) programmer(
 .clk_50(clk),.reset_n(loader_resetn),.switch_n(switches),.uart_rx(rx),.uart_tx(load_tx),.debug_clk(),
 .segment_n(),.digit_n(),.led_n(),.spi_cs_flash_n(load_cs),.spi_cs_ram_n(load_ram_cs),.spi_sck(load_sck),.spi_mosi(load_mosi),.spi_miso(miso));
 tri1 miso;
 femto_23k256_top #(.SPI_CLK_DIV(SPI_DIV),.RAM_HALF_DIV(1)) dut(
  .clk_50(clk),.reset_n(resetn),.switch_n(switches),.uart_rx(rx),.uart_tx(runtime_tx),.debug_clk(),
  .segment_n(),.digit_n(),.led_n(),.spi_cs_flash_n(runtime_cs),.spi_cs_ram_n(runtime_ram_cs),.spi_sck(runtime_sck),.spi_mosi(runtime_mosi),.spi_miso(miso));
 flash_model #(.BLOCKS(BLOCKS)) flash(.clk(dut.clk),.abort_frame(!loader_resetn),.cpu_owner(dut.cpu_resetn),
  .cs_n(cs_n),.sck(sck),.mosi(mosi),.miso(miso));
 sram23k256_model ram(.cs_n(ram_cs_n),.sck(sck),.mosi(mosi),.miso(miso));
 always @(posedge dut.clk)begin
  if(!cs_n && !ram_cs_n)$fatal(1,"Both devices selected on shared SPI");
  if(dut.cpu_resetn && (!dut.ram_done || ram.mode!=8'h40))$fatal(1,"CPU released before SRAM setup");
  if(dut.resetn && dut.ram_failed)$fatal(1,"RAM self-test failed %h",dut.ram_error);
 end
 always @(posedge cs_n)if(runtime_selected && loader_resetn && flash.bits>0)
  if(flash.command!=8'h03)$fatal(1,"Runtime sent non-read Flash command %h",flash.command);
 // Runtime initialization must not touch SRAM-array contents.
 initial begin #1;ram.memory[16'h1234]=8'ha7;end
 always @(posedge dut.cpu_resetn)begin
  if(ram.read_frames!=0 || ram.write_frames!=0 || ram.memory[16'h1234]!==8'ha7)
   $fatal(1,"Initialization modified SRAM array");
 end
 reg [7:0] received[0:8191];
 reg [31:0] arch[0:31];
 reg [31:0] saved_t0,saved_t1,saved_t2,saved_t3,saved_sp;
 integer j,restored_irqs=0;
 reg in_handler=0;
 reg stack_initialized=0;
 always @(posedge dut.clk)begin
  if(!dut.cpu_resetn)stack_initialized<=0;
  else if(dut.soc.sp==32'h18000)stack_initialized<=1;
 end
 always @(posedge dut.clk)begin
  if(!dut.cpu_resetn)begin
   for(j=0;j<32;j=j+1)arch[j]=32'bx;
   in_handler=0;
  end else begin
   if(dut.soc.CPU.writeBack && dut.soc.CPU.rdId!=0)arch[dut.soc.CPU.rdId]=dut.soc.CPU.writeBackData;
   if(!in_handler && dut.soc.CPU.mcause && dut.soc.CPU.state==dut.soc.CPU.FETCH_INSTR && dut.soc.CPU.PC==dut.soc.CPU.mtvec)begin
    saved_t0=arch[5];saved_t1=arch[6];saved_t2=arch[7];saved_t3=arch[28];saved_sp=arch[2];in_handler=1;
   end
   if(in_handler && dut.soc.CPU.state==dut.soc.CPU.EXECUTE && dut.soc.CPU.interrupt_return)begin
    if(arch[5]!==saved_t0 || arch[6]!==saved_t1 || arch[7]!==saved_t2 || arch[28]!==saved_t3 || arch[2]!==saved_sp)
     $fatal(1,"ISR did not restore t0/t1/t2/t3/sp");
    restored_irqs=restored_irqs+1;in_handler=0;
   end
  end
 end
 integer written=0,consumed=0,b;
 reg [63:0] cycle_counter=0,total_calc_cycles=0;
 always @(posedge dut.clk)cycle_counter<=cycle_counter+1;
 integer stack_reads=0,stack_writes=0,variable_reads=0,variable_writes=0;
 integer peak_stack_bytes=0;
 always @(posedge dut.clk)if(dut.cpu_resetn)begin
 if(dut.soc.address[31:16]==16'h0001)begin
 if(dut.soc.rstrb)stack_reads=stack_reads+1;
 if(|dut.soc.wmask)stack_writes=stack_writes+1;end
 if(dut.soc.address[31:16]==16'h0041)begin
 if(dut.soc.rstrb)variable_reads=variable_reads+1;
 if(|dut.soc.wmask)variable_writes=variable_writes+1;end
 end
 integer rx_irqs=0,tx_irqs=0,sent=0;
 reg [7:0] value;
 always @(posedge dut.clk)begin
  if(programmer.resetn && programmer.failed)$fatal(1,"Loader failed %h",programmer.error_code);
  if(dut.cpu_resetn)begin
   if(stack_initialized && 98304-dut.soc.sp>peak_stack_bytes)peak_stack_bytes=98304-dut.soc.sp;
   if(dut.soc.per_uart.irq_rx)rx_irqs=rx_irqs+1;
   if(dut.soc.per_uart.irq_tx)tx_irqs=tx_irqs+1;
   if(dut.soc.sp<32'h17f00 || dut.soc.sp>32'h18000)
    if(dut.soc.pc>8)$fatal(1,"Stack outside expected range %h",dut.soc.sp);
  end
 end
 initial forever begin
  @(negedge tx);#(BIT_NS/2);if(tx!==0)$fatal(1,"TX start");
  for(b=0;b<8;b=b+1)begin #(BIT_NS);value[b]=tx;end
  #(BIT_NS);if(tx!==1)$fatal(1,"TX stop");
  received[written]=value;written=written+1;
 end
 task expect_text(input string expected);
  integer i;
  begin
   for(i=0;i<expected.len();i=i+1)begin
    wait(written>consumed);
    if(received[consumed]!==expected[i])
     $fatal(1,"TX mismatch at %0d: %h expected %h in '%s'",consumed,received[consumed],expected[i],expected);
    consumed=consumed+1;
   end
  end
 endtask
 task send_byte(input [7:0] data);
  integer i;
  begin
   rx=0;#(BIT_NS);
   for(i=0;i<8;i=i+1)begin rx=data[i];#(BIT_NS);end
   rx=1;#(BIT_NS*2);
   sent=sent+1;
   wait(written>consumed);
   if(received[consumed]!==data)$fatal(1,"Echo mismatch %h != %h",received[consumed],data);
   consumed=consumed+1;
  end
 endtask
 task calculate(input string expression,input string response,input [31:0] result,input integer error);
  integer i;
  reg [63:0] start_cycles,elapsed;
  begin
   @(negedge dut.clk);start_cycles=cycle_counter;
   for(i=0;i<expression.len();i=i+1)send_byte(expression[i]);
   send_byte(10);
   expect_text(response);
   expect_text($sformatf("%c> ",10));
   elapsed=cycle_counter-start_cycles;total_calc_cycles=total_calc_cycles+elapsed;
   $display("PERF_CALC: %s cycles=%0d",expression,elapsed);
   wait(dut.soc.CPU.mcause==0);
   if(dut.calculation_done!== (error ? 2:1))$fatal(1,"Result/error flag");
   if(!error && dut.sum!==result)$fatal(1,"Display result %h expected %h",dut.sum,result);
   $display("CASE PASS: %s -> %s",expression,response);
  end
 endtask
 initial begin
  if($test$plusargs("waves"))begin
   $dumpfile("calculator.fst");
   $dumpvars(0,calculator_tb.dut,calculator_tb.programmer);
   $dumpvars(1,calculator_tb.flash,calculator_tb.ram);
   $dumpvars(0,clk,resetn,loader_resetn,runtime_selected,cs_n,ram_cs_n,sck,mosi,miso,tx,rx,value,sent,restored_irqs);
   $dumpvars(0,dut.soc.CPU.registerFile[0],dut.soc.CPU.registerFile[1],dut.soc.CPU.registerFile[2],
    dut.soc.CPU.registerFile[5],dut.soc.CPU.registerFile[6],dut.soc.CPU.registerFile[7],
    dut.soc.CPU.registerFile[8],dut.soc.CPU.registerFile[9],dut.soc.CPU.registerFile[10],
    dut.soc.CPU.registerFile[18],dut.soc.CPU.registerFile[20],dut.soc.CPU.registerFile[28],
    dut.soc.CPU.registerFile[29],dut.soc.CPU.registerFile[30],dut.soc.CPU.registerFile[31]);
  end
  repeat(10)@(negedge clk);loader_resetn=1;
  expect_text($sformatf("BOOT FLASH START%cJEDEC: EF4018 OK%cFLASH PROGRAM VERIFIED%cFLASH READY%c",10,10,10,10));
  wait(programmer.done);
  if(load_ram_cs!==1)$fatal(1,"Programmer selected RAM");
  @(negedge clk);resetn=1;
  expect_text($sformatf("Hola mundo%c",10));
  expect_text($sformatf("CALC 23K256 IRQ%c0..9999: + - * / (entera)%c> ",10,10));
  calculate("7+5","= 12",12,0);
  calculate("3-8","= -5",32'hfffffffb,0);
  calculate("12*34","= 408",408,0);
  calculate("81/9","= 9",9,0);
  calculate("7/2","= 3",3,0);
  calculate("9/0","ERR division por cero",0,1);
  calculate("12?3","ERR formato",0,1);
  calculate("10000+1","ERR formato",0,1);
  calculate("9999*9999","= 99980001",99980001,0);
  calculate("0+0","= 0",0,0);
  calculate(" 12 + 3 ","= 15",15,0);
  calculate("1+1","= 2",2,0);
  wait(dut.soc.CPU.mcause==0);#(BIT_NS*3);
  begin : external_irq_test
   integer before_count,before_restore;
   before_count=dut.irq_count;before_restore=restored_irqs;
   switches[3]=0;
   wait(dut.irq_count>before_count);wait(restored_irqs>before_restore);
   #(BIT_NS*4);
   if(dut.irq_count!=before_count+1)$fatal(1,"Held external IRQ retriggered");
   switches[3]=1;#(BIT_NS*3);
   before_count=dut.irq_count;before_restore=restored_irqs;switches[3]=0;
   wait(dut.irq_count>before_count);wait(restored_irqs>before_restore);
   switches[3]=1;#(BIT_NS*3);
   $display("PASS: external IRQ held/rearm, ISR restore and MRET");
  end
  if(rx_irqs!=sent)$fatal(1,"RX IRQ total %0d expected %0d",rx_irqs,sent);
  if(tx_irqs<100 || dut.irq_count<rx_irqs+tx_irqs-2)$fatal(1,"TX/CPU IRQ accounting");
  if(flash.erase_count!=1 || flash.program_count!=BLOCKS || flash.cpu_reads<100)
   $fatal(1,"Flash programming/execution mismatch");
  if(ram.read_frames<100 || ram.write_frames<100)$fatal(1,"External SRAM not exercised by CPU");
  $display("EXTERNAL_RAM_FRAMES: reads=%0d writes=%0d",ram.read_frames,ram.write_frames);
  $display("MEMORY_TRAFFIC: stack_rd=%0d stack_wr=%0d var_rd=%0d var_wr=%0d",stack_reads,stack_writes,variable_reads,variable_writes);
  if(stack_reads==0 || stack_writes==0) $fatal(1,"Stack not exercised");
  if(restored_irqs<100)$fatal(1,"ISR restore coverage too low");
  $display("PEAK_STACK_BYTES: %0d",peak_stack_bytes);
  $display("ISR_RESTORED: %0d",restored_irqs);
  $display("PERF_TOTAL: cycles=%0d",total_calc_cycles);
  $display("PASS: calculator, external Flash and 23K256, RX/TX IRQ, %0d echoed bytes, errors/recovery, display result, stack; SPI_DIV=%0d",sent,SPI_DIV);
  $finish;
 end
 initial begin #1500000000;$fatal(1,"Timeout, consumed=%0d written=%0d pc=%h",consumed,written,dut.soc.pc);end
endmodule
