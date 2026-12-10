// Configure 23K256 sequential mode. No RAM-array read or write here.
module SRAM23K256Init #(parameter HALF_DIV=16)(
 input clk,input resetn,input miso,output cs_n,output sck,output mosi,
 output reg done,output reg failed,output reg [7:0] error_code,
 output [7:0] debug_state);
 reg [7:0] state,command;
 reg start;
 wire busy,valid;
 wire [31:0] data;
 assign debug_state=state;
 SRAM23K256SPI #(.HALF_DIV(HALF_DIV)) engine(.clk(clk),.resetn(resetn),.start(start),
 .command(command),.address(16'd0),.tx_data(32'h40),.miso(miso),
 .cs_n(cs_n),.sck(sck),.mosi(mosi),.busy(busy),.valid(valid),.data(data));
 always @(posedge clk)begin
  if(!resetn)begin state<=0;command<=0;start<=0;done<=0;failed<=0;error_code<=0;end
  else begin
   start<=0;
   case(state)
    0:begin command<=8'h01;start<=1;state<=1;end
    1:if(valid)state<=2;
    2:begin command<=8'h05;start<=1;state<=3;end
    3:if(valid)begin
     if(data[7:0]==8'h40)begin done<=1;state<=4;end
     else begin failed<=1;error_code<=1;state<=8'hff;end
    end
    default:begin end
   endcase
  end
 end
endmodule
