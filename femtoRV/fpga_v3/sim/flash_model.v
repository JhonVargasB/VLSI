`timescale 1ns/1ps
module flash_model #(parameter BLOCKS=13)(input wire clk,input wire abort_frame,input wire cpu_owner,
 input wire cs_n,input wire sck,input wire mosi,output reg miso);
 reg [7:0] memory[0:4095];
 reg [127:0] image[0:BLOCKS-1];
 reg [7:0] program_buffer[0:15];
 reg wel=0;
 integer busy_cycles=0,bits=0,erase_count=0,program_count=0,cpu_reads=0;
 integer i,j;
 reg [7:0] command=0,byte_in=0;
 reg [23:0] address=0;
 localparam [23:0] ID=24'hef4018;
 wire [7:0] status={6'b0,wel,busy_cycles!=0};
 initial begin
  miso=1'bz;
  for(i=0;i<4096;i=i+1)memory[i]=8'hff;
  $readmemh("firmware_blocks.hex",image);
 end
 always @(posedge clk)if(busy_cycles>0)busy_cycles=busy_cycles-1;
 always @(negedge cs_n)begin bits=0;command=0;address=0;byte_in=0;end
 always @(posedge sck)if(!cs_n)begin
  if(bits<8)command={command[6:0],mosi};
  else if((command==8'h03 || command==8'h02 || command==8'h20) && bits<32)address={address[22:0],mosi};
  else if(command==8'h02 && bits>=32)begin
   byte_in={byte_in[6:0],mosi};
   if((bits-32)%8==7)begin
    if((bits-32)/8>15)$fatal(1,"Program data exceeds 16 bytes");
    program_buffer[(bits-32)/8]=byte_in;
   end
  end
  bits=bits+1;
  if(bits==8 && command!=8'h9f && command!=8'h05 && command!=8'h06 && command!=8'h20 && command!=8'h02 && command!=8'h03)
   $fatal(1,"Invalid command %h",command);
 end
 always @(negedge sck)if(!cs_n)begin
  if(command==8'h9f && bits>=8 && bits<32)miso=ID[31-bits];
  if(command==8'h05 && bits>=8 && bits<16)miso=status[15-bits];
  if(command==8'h03 && bits>=32)begin
   if(address+(bits-32)/8>=4096)$fatal(1,"Flash read outside test image sector %h",address);
   miso=memory[address+(bits-32)/8][7-(bits-32)%8];
  end
 end
 always @(posedge cs_n)begin
  miso=1'bz;
  if(bits>0 && !abort_frame)begin
   if(cpu_owner && command!=8'h03)$fatal(1,"CPU stage modified Flash");
   case(command)
    8'h9f:if(bits!=32)$fatal(1,"JEDEC length");
    8'h05:if(bits!=16)$fatal(1,"Status length");
    8'h06:begin if(bits!=8 || busy_cycles!=0)$fatal(1,"WREN invalid");wel=1;end
    8'h20:begin
     if(bits!=32 || !wel || busy_cycles!=0 || address!=0)$fatal(1,"Invalid erase %h",address);
     for(j=0;j<4096;j=j+1)memory[j]=8'hff;
     erase_count=erase_count+1;wel=0;busy_cycles=500;
    end
    8'h02:begin
     if(bits!=160 || !wel || busy_cycles!=0 || address[3:0]!=0 || address>=BLOCKS*16)$fatal(1,"Invalid program %h",address);
     for(j=0;j<16;j=j+1)begin
      if(program_buffer[j]!==image[address/16][127-8*j -:8])$fatal(1,"Firmware byte order mismatch at %h",address+j);
      memory[address+j]=memory[address+j]&program_buffer[j];
     end
     program_count=program_count+1;wel=0;busy_cycles=200;
    end
    8'h03:begin
     if(busy_cycles!=0)$fatal(1,"Read while busy");
     if(cpu_owner)begin if(bits!=64)$fatal(1,"CPU read length %0d",bits);cpu_reads=cpu_reads+1;end
     else if(bits!=160)$fatal(1,"Loader read length %0d",bits);
    end
   endcase
  end
 end
endmodule
