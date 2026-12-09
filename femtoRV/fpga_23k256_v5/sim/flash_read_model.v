`timescale 1ns/1ps
module flash_read_model(input cs_n,input sck,input mosi,output reg miso);
 reg [7:0] command=0;
 reg [23:0] address=0;
 integer bits=0,frames=0;
 reg [7:0] value;
 function [7:0] byte_at(input [23:0] a);
  begin byte_at=a[7:0]^a[15:8]^a[23:16]^8'ha6;end
 endfunction
 initial miso=1'bz;
 always @(negedge cs_n)begin bits=0;command=0;address=0;end
 always @(posedge sck)if(!cs_n)begin
  if(bits<8)command={command[6:0],mosi};
  else if(bits<32)address={address[22:0],mosi};
  bits=bits+1;
  if(bits==8 && command!=8'h03)$fatal(1,"Flash should only receive READ");
 end
 always @(negedge sck)if(!cs_n && command==8'h03 && bits>=32)begin
  value=byte_at(address+(bits-32)/8);miso=value[7-(bits-32)%8];
 end
 always @(posedge cs_n)begin
  miso=1'bz;
  if(bits>0)begin
   if(bits!=64)$fatal(1,"Flash address must be 24 bits; frame=%0d",bits);
   frames=frames+1;
  end
 end
endmodule
