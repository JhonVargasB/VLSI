`timescale 1ns/1ps
module spi_tb;
  parameter DIV=2;
  reg clk=0, resetn=0;
  always #5 clk=~clk;
  reg cs_flash=0,cs_ram=0,rstrb=0;
  reg [31:0] addr=0,wdata=0;
  reg [3:0] wmask=0;
  wire [31:0] rdata;
  wire busy,sck,mosi,flash_cs,ram_cs;
  tri miso;
  Unified_SPI_Controller #(.CLK_DIV(DIV)) dut(
    .clk(clk),.resetn(resetn),.cs_flash(cs_flash),.cs_ram(cs_ram),
    .mem_addr(addr),.mem_wdata(wdata),.mem_wmask(wmask),.mem_rstrb(rstrb),
    .mem_rdata(rdata),.mem_busy(busy),.spi_cs_flash_n(flash_cs),
    .spi_cs_ram_n(ram_cs),.spi_sck(sck),.spi_mosi(mosi),.spi_miso(miso));
  spi_memory flash(flash_cs,sck,mosi,miso);
  spi_memory ram(ram_cs,sck,mosi,miso);
  integer k;
  reg [31:0] expected;
  always @(posedge clk) if(resetn && !flash_cs && !ram_cs)
    $fatal(1,"SPI CS collision");
  task access(input ram_select,input write_op,input [31:0] address,input [31:0] data);
    begin
      @(negedge clk);
      cs_flash=!ram_select; cs_ram=ram_select;
      addr=address; wdata=data; wmask=write_op?4'hf:0; rstrb=!write_op;
      #1;
      if(!busy) $fatal(1,"Request must assert busy before acceptance edge");
      @(negedge clk); wmask=0; rstrb=0;
      wait(!busy);
      @(negedge clk);
    end
  endtask
  initial begin
    repeat(4) @(negedge clk); resetn=1;
    // Exercise every byte value and back-to-back reads/writes; aligned words.
    for(k=0;k<64;k=k+1) begin
      expected={8'(4*k+3),8'(4*k+2),8'(4*k+1),8'(4*k)};
      flash.memory[4*k]=expected[7:0];
      flash.memory[4*k+1]=expected[15:8];
      flash.memory[4*k+2]=expected[23:16];
      flash.memory[4*k+3]=expected[31:24];
      access(0,0,4*k,0);
      if(rdata!==expected) $fatal(1,"Flash address %h: %h != %h",4*k,rdata,expected);
      access(1,1,32'h10000+4*k,~expected);
      access(1,0,32'h10000+4*k,0);
      if(rdata!==~expected) $fatal(1,"RAM readback mismatch at %h",4*k);
      if(ram.memory[4*k]!==~expected[7:0]) $fatal(1,"RAM endian mismatch");
      repeat(k%3) @(negedge clk);
    end
    // The UART range is not allowed to start a SPI operation.
    cs_flash=0; cs_ram=0; addr=32'h400008; rstrb=1; wmask=4'hf;
    repeat(5) @(negedge clk);
    if(busy || !flash_cs || !ram_cs) $fatal(1,"Unselected access started SPI");
    rstrb=0; wmask=0;
    if(flash.transactions!=64 || ram.transactions!=192) $fatal(1,"Unexpected SPI transaction count");
    $display("PASS: SPI DIV=%0d, 64 Flash reads and 64 full-word RAM round trips",DIV);
    $finish;
  end
  initial begin #10000000; $fatal(1,"SPI timeout"); end
endmodule
