`timescale 1ns/1ps
// Independent mode-0 model: command 03 read, 02 write, 06 write-enable.
// 24-bit byte addresses, MSB first. WREN is accepted as a no-op for SRAM.
module spi_memory(input cs_n, input sck, input mosi, output reg miso);
  reg [7:0] memory [0:65535];
  reg [7:0] command, byte_in;
  reg [23:0] address;
  integer bits, index;
  integer transactions = 0;
  initial begin
    miso=1'bz; bits=0; command=0; address=0; byte_in=0;
    for(index=0;index<65536;index=index+1) memory[index]=0;
  end
  always @(negedge cs_n) begin
    bits=0; command=0; address=0; byte_in=0;
  end
  always @(posedge sck) if (!cs_n) begin
    if (bits<8) command={command[6:0],mosi};
    else if(bits<32) address={address[22:0],mosi};
    else if(command==8'h02) begin
      byte_in={byte_in[6:0],mosi};
      if ((bits-32)%8==7) memory[(address+(bits-32)/8)&16'hffff]=byte_in;
    end
    bits=bits+1;
    if(bits==8 && command!=8'h03 && command!=8'h02 && command!=8'h06)
      $fatal(1,"Invalid SPI command %h",command);
  end
  always @(negedge sck) if (!cs_n && command==8'h03 && bits>=32)
    miso=memory[(address+(bits-32)/8)&16'hffff][7-(bits-32)%8];
  always @(posedge cs_n) begin
    miso=1'bz;
    if(bits!=0) begin
      transactions=transactions+1;
      if(command==8'h06 ? bits!=8 : bits!=64)
        $fatal(1,"Incomplete SPI frame: command=%h bits=%0d",command,bits);
    end
  end
endmodule
