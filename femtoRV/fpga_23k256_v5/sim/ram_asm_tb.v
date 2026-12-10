`timescale 1ns/1ps
module ram_asm_tb;
 parameter BLOCKS=32,WORDS=32,FAULT=0;
 localparam real BIT=1000000000.0/115200;
 reg clk=0,resetn=0;always #10 clk=~clk;
 wire cs,rcs,sck,mosi,tx;tri1 miso;
 femto_23k256_top #(.RAM_HALF_DIV(1)) dut(.clk_50(clk),.reset_n(resetn),.switch_n(4'hf),.uart_rx(1'b1),.uart_tx(tx),.debug_clk(),.segment_n(),.digit_n(),.led_n(),.spi_cs_flash_n(cs),.spi_cs_ram_n(rcs),.spi_sck(sck),.spi_mosi(mosi),.spi_miso(miso));
 flash_model #(.BLOCKS(BLOCKS)) flash(.clk(dut.clk),.abort_frame(!resetn),.cpu_owner(dut.cpu_resetn),.cs_n(cs),.sck(sck),.mosi(mosi),.miso(miso));
 sram23k256_model #(.FAULT(FAULT)) ram(.cs_n(rcs),.sck(sck),.mosi(mosi),.miso(miso));
 integer i,b,position=0;reg [7:0] value;string expected;
 initial begin
  if(FAULT==0)expected=$sformatf("Hola mundo%cRAM ASM START%cRAM ASM A OK%cRAM ASM PASS%c",10,10,10,10);
  else expected=$sformatf("Hola mundo%cRAM ASM START%cRAM ASM FAIL%c",10,10,10);
  #1;for(i=0;i<BLOCKS*16;i=i+1)flash.memory[i]=flash.image[i/16][127-8*(i%16) -:8];
  ram.memory[16'h1234]=8'ha7;
  repeat(10)@(negedge clk);resetn=1;
 end
 initial forever begin
  @(negedge tx);#(BIT/2);if(tx!==0)$fatal(1,"Start");
  for(b=0;b<8;b=b+1)begin #(BIT);value[b]=tx;end
  #(BIT);if(tx!==1)$fatal(1,"Stop");
  if(value!==expected[position])$fatal(1,"UART pos=%0d got=%h expected=%h",position,value,expected[position]);
  position=position+1;
  if(position==expected.len())begin
   if(ram.memory[16'h1234]!==8'ha7)$fatal(1,"Outside diagnostic range modified");
   if(FAULT==0 && (ram.read_frames!=2*WORDS || ram.write_frames!=2*WORDS || dut.calculation_done!=1))$fatal(1,"Missing full two-pass diagnostic");
   if(FAULT!=0 && dut.calculation_done!=2)$fatal(1,"Missing diagnostic error flag");
   $display("PASS: CPU executes RAM ASM, FAULT=%0d reads=%0d writes=%0d",FAULT,ram.read_frames,ram.write_frames);$finish;
  end
 end
 initial begin #100000000;$fatal(1,"Timeout PC=%h",dut.soc.pc);end
endmodule
