// Mode-0 engine, restricted to JEDEC/status/WREN/4KiB erase/16-byte PP/read.
module FlashTestSPI #(parameter integer HALF_DIV=16)(
 input wire clk,input wire resetn,input wire start,input wire [7:0] command,
 input wire [23:0] address,input wire [127:0] tx_data,input wire miso,
 output reg cs_n,output reg sck,output wire mosi,
 output reg busy,output reg valid,output reg [127:0] data);
 reg [15:0] divider;
 reg [7:0] bit_count,last_bit,rx_start;
 reg receive_data;
 reg [159:0] tx_shift;
 reg [127:0] rx_shift;
 assign mosi=tx_shift[159];
 always @(posedge clk)begin
  if(!resetn)begin
   cs_n<=1;sck<=0;busy<=0;valid<=0;data<=0;divider<=0;
   bit_count<=0;last_bit<=0;rx_start<=0;receive_data<=0;tx_shift<=0;rx_shift<=0;
  end else begin
   valid<=0;
   if(!busy)begin
    cs_n<=1;sck<=0;divider<=0;
    if(start)begin
     bit_count<=0;rx_shift<=0;
     case(command)
      8'h9f,8'h05,8'h06:begin
       busy<=1;cs_n<=0;tx_shift<={command,152'b0};rx_start<=8;
       receive_data<=command!=8'h06;
       last_bit<=command==8'h9f ? 8'd31:command==8'h05 ? 8'd15:8'd7;
      end
      8'h20,8'h02,8'h03:begin
       busy<=1;cs_n<=0;tx_shift<={command,address,tx_data};rx_start<=32;
       receive_data<=command==8'h03;
       last_bit<=command==8'h20 ? 8'd31:8'd159;
      end
      default:begin busy<=0;cs_n<=1;end
     endcase
    end
   end else if(divider==HALF_DIV-1)begin
    divider<=0;sck<=~sck;
    if(!sck)begin
     if(receive_data && bit_count>=rx_start)rx_shift<={rx_shift[126:0],miso};
    end else if(bit_count==last_bit)begin
     cs_n<=1;busy<=0;data<=rx_shift;valid<=1;
    end else begin
     bit_count<=bit_count+1'b1;tx_shift<={tx_shift[158:0],1'b0};
    end
   end else divider<=divider+1'b1;
  end
 end
endmodule
