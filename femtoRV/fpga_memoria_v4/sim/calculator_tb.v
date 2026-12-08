`timescale 1ns/1ps
module calculator_tb;
 parameter BLOCKS=59;
 parameter SPI_DIV=2;
 localparam real BIT_NS=1000000000.0/115200;
 reg clk=0,resetn=0,rx=1;
 reg [3:0] switches=4'hf;
 always #10 clk=~clk;
 wire cs_n,sck,mosi,miso,tx;
 femto_flash_irq_top #(.IMAGE_BLOCKS(BLOCKS),.SPI_CLK_DIV(SPI_DIV),.LOADER_HALF_DIV(1),.BOOT_CYCLES(100)) dut(
  .clk_50(clk),.reset_n(resetn),.switch_n(switches),.uart_rx(rx),.uart_tx(tx),.debug_clk(),
  .segment_n(),.digit_n(),.led_n(),.spi_cs_flash_n(cs_n),.spi_sck(sck),.spi_mosi(mosi),.spi_miso(miso));
 flash_model #(.BLOCKS(BLOCKS)) flash(.clk(dut.clk),.abort_frame(!resetn),.cpu_owner(dut.boot_done),
  .cs_n(cs_n),.sck(sck),.mosi(mosi),.miso(miso));
 reg [7:0] received[0:8191];
 reg [31:0] arch[0:31];
 reg [31:0] saved_t0,saved_t1,saved_t2,saved_t3,saved_sp;
 integer j,restored_irqs=0;
 reg in_handler=0;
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
  if(dut.resetn && dut.boot_failed)$fatal(1,"Loader failed %h",dut.boot_error);
  if(dut.cpu_resetn)begin
   if(dut.soc.pc>=8 && dut.soc.sp!=0 && 65664-dut.soc.sp>peak_stack_bytes)peak_stack_bytes=65664-dut.soc.sp;
   if(dut.soc.per_uart.irq_rx)rx_irqs=rx_irqs+1;
   if(dut.soc.per_uart.irq_tx)tx_irqs=tx_irqs+1;
   if(dut.soc.sp<32'h10000 || dut.soc.sp>32'h10080)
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
   $dumpfile("calculator.vcd");$dumpvars(0,calculator_tb.dut);
  end
  repeat(10)@(negedge clk);resetn=1;
  expect_text($sformatf("BOOT FLASH START%cJEDEC: EF4018 OK%cFLASH PROGRAM VERIFIED%cBOOT FEMTO IRQ%c",10,10,10,10));
  expect_text($sformatf("CALC UART IRQ%c0..9999: + - * / (entera)%c> ",10,10));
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
  if(rx_irqs!=sent)$fatal(1,"RX IRQ total %0d expected %0d",rx_irqs,sent);
  if(tx_irqs<100 || dut.irq_count<rx_irqs+tx_irqs-2)$fatal(1,"TX/CPU IRQ accounting");
  if(flash.erase_count!=1 || flash.program_count!=BLOCKS || flash.cpu_reads<100)
   $fatal(1,"Flash programming/execution mismatch");
  $display("MEMORY_TRAFFIC: stack_rd=%0d stack_wr=%0d var_rd=%0d var_wr=%0d",stack_reads,stack_writes,variable_reads,variable_writes);
  if(stack_reads==0 || stack_writes==0) $fatal(1,"Stack not exercised");
  if(variable_reads==0 || variable_writes==0) $fatal(1,"Variables not exercised");
  if(restored_irqs<100)$fatal(1,"ISR restore coverage too low");
  $display("PEAK_STACK_BYTES: %0d",peak_stack_bytes);
  $display("ISR_RESTORED: %0d",restored_irqs);
  $display("PERF_TOTAL: cycles=%0d",total_calc_cycles);
  $display("PASS: calculator, external Flash, RX/TX IRQ, %0d echoed bytes, errors/recovery, display result, stack; SPI_DIV=%0d",sent,SPI_DIV);
  $finish;
 end
 initial begin #1500000000;$fatal(1,"Timeout, consumed=%0d written=%0d pc=%h",consumed,written,dut.soc.pc);end
endmodule
