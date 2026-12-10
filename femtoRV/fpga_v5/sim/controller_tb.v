`timescale 1ns/1ps
module controller_tb;
 parameter DIV=2;
 reg clk=0,resetn=0,cs_flash=0,cs_ram=0,rd=0;
 reg [31:0] address=0,wdata=0;
 reg [3:0] mask=0;
 wire [31:0] rdata;
 wire busy,flash_cs,ram_cs,sck,mosi;
 tri1 miso;
 reg [31:0] last_read,expected,new_data;
 integer m,lane,old_frames;
 always #22.222 clk=~clk;
 UnifiedSPI23K256 #(.CLK_DIV(DIV)) dut(.clk(clk),.resetn(resetn),
 .cs_flash(cs_flash),.cs_ram(cs_ram),.mem_addr(address),.mem_wdata(wdata),
 .mem_wmask(mask),.mem_rstrb(rd),.mem_rdata(rdata),.mem_busy(busy),
 .spi_cs_flash_n(flash_cs),.spi_cs_ram_n(ram_cs),.spi_sck(sck),.spi_mosi(mosi),.spi_miso(miso));
 sram23k256_model ram(.cs_n(ram_cs),.sck(sck),.mosi(mosi),.miso(miso));
 flash_read_model flash(.cs_n(flash_cs),.sck(sck),.mosi(mosi),.miso(miso));
 always @(posedge clk)if(resetn && !flash_cs && !ram_cs)$fatal(1,"Both SPI devices selected");
 function [7:0] flash_byte(input [23:0] a);
  begin flash_byte=a[7:0]^a[15:8]^a[23:16]^8'ha6;end
 endfunction
 function [31:0] flash_word(input [23:0] a);
  reg [23:0] aligned;
  begin
   aligned={a[23:2],2'b00};
   flash_word={flash_byte(aligned+3),flash_byte(aligned+2),flash_byte(aligned+1),flash_byte(aligned)};
  end
 endfunction
 task request(input is_ram,input reading,input [31:0] a,d,input [3:0] wm);
  begin
   @(negedge clk);cs_ram=is_ram;cs_flash=!is_ram;rd=reading;mask=wm;address=a;wdata=d;
   #1;if(!busy)$fatal(1,"Busy not asserted immediately");
   @(negedge clk);rd=0;mask=0;cs_ram=0;cs_flash=0;
   wait(!busy);last_read=rdata;
   @(negedge clk);
  end
 endtask
 initial begin
  // This unit checks the run-time controller; initialization is tested separately.
  ram.mode=8'h40;
  repeat(5)@(negedge clk);resetn=1;
  for(m=0;m<16;m=m+1)begin
   request(1,0,32'h10020,32'h89abcdef,15);
   expected=32'h89abcdef;new_data=32'ha55a3cc3^m;
   if(m!=0)request(1,0,32'h10020,new_data,m);
   for(lane=0;lane<4;lane=lane+1)if((m>>lane)&1)expected[8*lane+:8]=new_data[8*lane+:8];
   request(1,1,32'h10020,0,0);
   if(last_read!==expected)$fatal(1,"Byte-mask/little-endian failure mask=%h got=%h expected=%h",m,last_read,expected);
   request(0,1,32'h123456,0,0);
   if(last_read!==flash_word(24'h123456))$fatal(1,"Flash 24-bit address or byte order");
  end
  request(1,0,32'h17ffc,32'h01234567,15);
  request(1,1,32'h1fffc,0,0);
  if(last_read!==32'h01234567)$fatal(1,"32-KiB SRAM address alias");
  old_frames=ram.write_frames;
  @(negedge clk);cs_ram=1;mask=0;rd=0;
  repeat(20)@(negedge clk);
  if(busy || ram.write_frames!=old_frames)$fatal(1,"Zero mask issued a transfer");
  cs_ram=0;
  if(flash.frames!=16 || ram.write_frames!=32)$fatal(1,"Transaction coverage mismatch");
  $display("PASS: shared SPI DIV=%0d, Flash 24-bit/RAM 16-bit headers, no WREN, all 16 masks, atomic RMW, little endian, capacity alias, immediate busy",DIV);
  $finish;
 end
 initial begin #20000000;$fatal(1,"Controller timeout");end
endmodule
