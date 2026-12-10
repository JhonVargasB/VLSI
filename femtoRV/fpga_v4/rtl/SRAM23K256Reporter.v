module SRAM23K256Reporter(input clk,input resetn,input start,
 input [2:0] event_code,input [7:0] error,input [15:0] address,
 output tx,output busy);
 reg [255:0] message;
 reg [5:0] length,position;
 reg [2:0] state;
 reg [7:0] tx_data;
 reg tx_wr;
 wire tx_busy;
 assign busy=state!=0;
 function [7:0] hd(input [3:0] n);
  begin hd=n<10 ? 8'h30+{4'b0,n}:8'h41+{4'b0,n}-10;end
 endfunction
 uart #(.freq_hz(22500000),.baud(115200),.FRACTIONAL_BAUD(1)) uart0(
 .clk(clk),.reset(!resetn),.uart_rxd(1'b1),.uart_txd(tx),
 .rx_data(),.rx_avail(),.rx_error(),.rx_ack(1'b0),
 .tx_data(tx_data),.tx_wr(tx_wr),.tx_busy(tx_busy));
 always @(posedge clk)begin
  if(!resetn)begin state<=0;message<=0;length<=0;position<=0;tx_wr<=0;tx_data<=0;end
  else begin
   tx_wr<=0;
   case(state)
    0:if(start)begin
     state<=1;position<=0;
     case(event_code)
      0:begin message<="23K256 START\n";length<=13;end
      1:begin message<="MODE 40 OK\n";length<=11;end
      2:begin message<="BOUNDARY OK\n";length<=12;end
      3:begin message<="PASS A 32768 BYTES\n";length<=19;end
      4:begin message<="PASS B 32768 BYTES\n";length<=19;end
      5:begin message<="23K256 PASS\n";length<=12;end
      default:begin
       message<={"23K256 FAIL ",hd(error[7:4]),hd(error[3:0])," ADDR=",
                 hd(address[15:12]),hd(address[11:8]),hd(address[7:4]),hd(address[3:0]),8'h0a};
       length<=25;
      end
     endcase
    end
    1:begin tx_data<=message[8*(length-position)-1-:8];state<=2;end
    2:begin tx_wr<=1;state<=3;end
    3:if(tx_busy)state<=4;
    4:if(!tx_busy)begin
     if(position==length-1)state<=0;
     else begin position<=position+1'b1;state<=1;end
    end
    default:state<=0;
   endcase
  end
 end
endmodule
