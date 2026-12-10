// Mode-0 engine for 23K256: WRSR/RDSR and four-byte sequential READ/WRITE.
// No WREN. Addresses are 16 bits on the wire; A15 is don't-care in the chip.
module SRAM23K256SPI #(parameter HALF_DIV=16)(
 input clk,input resetn,input start,input [7:0] command,
 input [15:0] address,input [31:0] tx_data,input miso,
 output reg cs_n,output reg sck,output mosi,
 output reg busy,output reg valid,output reg [31:0] data);
 reg [15:0] divider;
 reg [5:0] bit_count,last_bit,rx_start;
 reg receive_data;
 reg [55:0] tx_shift;
 reg [31:0] rx_shift;
 assign mosi=tx_shift[55];
 always @(posedge clk)begin
  if(!resetn)begin
   cs_n<=1;sck<=0;busy<=0;valid<=0;data<=0;divider<=0;
   bit_count<=0;last_bit<=0;rx_start<=0;receive_data<=0;
   tx_shift<=0;rx_shift<=0;
  end else begin
   valid<=0;
   if(!busy)begin
    cs_n<=1;sck<=0;divider<=0;
    if(start)begin
     bit_count<=0;rx_shift<=0;
     case(command)
      8'h01,8'h05:begin
       busy<=1;cs_n<=0;tx_shift<={command,tx_data[7:0],40'b0};
       rx_start<=8;receive_data<=command==8'h05;last_bit<=15;
      end
      8'h02,8'h03:begin
       busy<=1;cs_n<=0;tx_shift<={command,address,tx_data};
       rx_start<=24;receive_data<=command==8'h03;last_bit<=55;
      end
      default:begin busy<=0;cs_n<=1;end
     endcase
    end
   end else if(divider==HALF_DIV-1)begin
    divider<=0;sck<=~sck;
    if(!sck)begin
     if(receive_data && bit_count>=rx_start)rx_shift<={rx_shift[30:0],miso};
    end else if(bit_count==last_bit)begin
     cs_n<=1;busy<=0;data<=rx_shift;valid<=1;
    end else begin
     bit_count<=bit_count+1'b1;tx_shift<={tx_shift[54:0],1'b0};
    end
   end else divider<=divider+1'b1;
  end
 end
endmodule
