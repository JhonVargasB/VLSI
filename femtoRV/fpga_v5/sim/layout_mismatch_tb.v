`timescale 1ns/1ps
module layout_mismatch_tb;
 parameter BLOCKS=60,WRONG=1;
 localparam real BIT=1000000000.0/115200;
 reg clk=0,resetn=0,rx=1;always #10 clk=~clk;
 wire cs,rcs,sck,mosi,tx;tri1 miso;
 femto_23k256_top #(.RAM_HALF_DIV(1)) dut(.clk_50(clk),.reset_n(resetn),.switch_n(4'hf),.uart_rx(rx),.uart_tx(tx),.debug_clk(),.segment_n(),.digit_n(),.led_n(),.spi_cs_flash_n(cs),.spi_cs_ram_n(rcs),.spi_sck(sck),.spi_mosi(mosi),.spi_miso(miso));
 flash_model #(.BLOCKS(BLOCKS)) flash(.clk(dut.clk),.abort_frame(!resetn),.cpu_owner(dut.cpu_resetn),.cs_n(cs),.sck(sck),.mosi(mosi),.miso(miso));
 sram23k256_model ram(.cs_n(rcs),.sck(sck),.mosi(mosi),.miso(miso));
 integer i,b,written=0,consumed=0,at_prompt;reg [7:0] data,received[0:255];
 initial begin
  #1;for(i=0;i<BLOCKS*16;i=i+1)flash.memory[i]=flash.image[i/16][127-8*(i%16) -:8];
  repeat(10)@(negedge clk);resetn=1;
 end
 initial forever begin
  @(negedge tx);#(BIT/2);
  for(b=0;b<8;b=b+1)begin #(BIT);data[b]=tx;end
  #(BIT);if(tx!==1)$fatal(1,"TX stop");
  received[written]=data;written=written+1;
 end
 task expect_text(input string text);
 integer j;begin
 for(j=0;j<text.len();j=j+1)begin
 wait(written>consumed);if(received[consumed]!==text[j])$fatal(1,"UART at %0d got=%h expected=%h",consumed,received[consumed],text[j]);consumed=consumed+1;
 end end endtask
 task send(input [7:0] value);
 integer j;begin rx=0;#(BIT);for(j=0;j<8;j=j+1)begin rx=value[j];#(BIT);end rx=1;#(BIT*2);
 wait(written>consumed);if(received[consumed]!==value)$fatal(1,"Echo");consumed=consumed+1;end endtask
 initial begin
 expect_text($sformatf("Hola mundo%c",10));
 if(WRONG)expect_text($sformatf("CALC 23K256 IRQ%c0..9999: + - * / (entera)%c> ",10,10));
 else expect_text($sformatf("CALC V5 SPI IRQ%c0..9999: + - * / (entera)%c> ",10,10));
 send("1");send("2");send("+");send("3");send(10);
 expect_text($sformatf("= 15%c> ",10));at_prompt=written;
 #2000000;
 if(WRONG)begin
 if(written!=at_prompt+1 || received[at_prompt]!==8'h35)$fatal(1,"Expected phantom 5; written=%0d baseline=%0d",written,at_prompt);
 $display("PASS: REPRODUCED phantom 0x35 after '= 15' with base firmware on V5 hardware (64-byte stack alias)");
 end else begin
 if(written!=at_prompt)$fatal(1,"Correct V5 firmware emitted extra bytes");
 $display("PASS: correct V5 firmware emits '= 15' and prompt WITHOUT phantom data");end
 $finish;
 end
 initial begin #100000000;$fatal(1,"Timeout pc=%h",dut.soc.pc);end
endmodule
