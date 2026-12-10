`timescale 1ns/1ps
// Independent byte-addressed model, including mode register, page/byte modes
// and 15-bit capacity wrap. No JEDEC or WREN command exists on this SRAM.
module sram23k256_model #(parameter FAULT=0)(
 input cs_n,input sck,input mosi,output reg miso);
 reg [7:0] memory[0:32767];
 reg [7:0] mode=0,command=0,byte_in=0;
 reg [15:0] address=0;
 integer bits=0,i,read_frames=0,write_frames=0,mode_writes=0,status_reads=0;
 wire [14:0] physical_address=FAULT==4 ? {1'b0,address[13:0]}:address[14:0];
 function [15:0] increment(input [15:0] a);
  begin
   case(mode[7:6])
    2'b01:increment={1'b0,a[14:0]}+16'd1;
    2'b10:increment={1'b0,a[14:5],a[4:0]+5'd1};
    default:increment=a;
   endcase
  end
 endfunction
 initial begin
  miso=1'bz;
  for(i=0;i<32768;i=i+1)memory[i]=8'hxx;
 end
 always @(negedge cs_n)begin
  if(sck!==0)$fatal(1,"23K256 CS asserted with SCK high");
  bits=0;command=0;address=0;byte_in=0;
 end
 always @(posedge sck)if(!cs_n)begin
  if(bits<8)command={command[6:0],mosi};
  else if((command==8'h02 || command==8'h03) && bits<24)address={address[14:0],mosi};
  else if(command==8'h01)byte_in={byte_in[6:0],mosi};
  else if(command==8'h02 && bits>=24)begin
   byte_in={byte_in[6:0],mosi};
   if((bits-24)%8==7)begin memory[physical_address]=byte_in;address=increment(address);end
  end else if(command==8'h03 && bits>=24 && (bits-24)%8==7)address=increment(address);
  bits=bits+1;
  if(bits==8 && command!=8'h01 && command!=8'h05 && command!=8'h02 && command!=8'h03)
   $fatal(1,"23K256 unsupported opcode %h (WREN is forbidden)",command);
 end
 always @(negedge sck)if(!cs_n)begin
  if(FAULT==1)miso=0;
  else if(FAULT==2)miso=1;
  else if(command==8'h05 && bits>=8 && bits<16)miso=mode[15-bits];
  else if(command==8'h03 && bits>=24)begin
   miso=memory[physical_address][7-(bits-24)%8];
   if(FAULT==5 && physical_address==15'h30)miso=~miso;
  end
 end
 always @(posedge cs_n)begin
  miso=1'bz;
  if(bits>0)case(command)
   8'h01:begin
    if(bits!=16)$fatal(1,"23K256 WRSR length %0d",bits);
    if(FAULT!=3)mode=byte_in&8'hc0;
    mode_writes=mode_writes+1;
   end
   8'h05:begin if(bits!=16)$fatal(1,"23K256 RDSR length %0d",bits);status_reads=status_reads+1;end
   8'h02:begin if(bits!=56)$fatal(1,"23K256 WRITE frame %0d, expected 24+32",bits);write_frames=write_frames+1;end
   8'h03:begin if(bits!=56)$fatal(1,"23K256 READ frame %0d, expected 24+32",bits);read_frames=read_frames+1;end
  endcase
 end
endmodule
