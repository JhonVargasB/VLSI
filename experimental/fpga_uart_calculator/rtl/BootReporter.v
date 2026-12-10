module BootReporter(input wire clk,input wire resetn,input wire start,
 input wire [2:0] event_code,input wire [23:0] value,input wire [7:0] code,
 output wire tx,output wire busy);
 reg [255:0] message;
 reg [5:0] length,position;
 reg [2:0] state;
 reg [7:0] tx_data;
 reg tx_wr;
 wire tx_busy;
 assign busy=state!=0;
 function [7:0] hd(input [3:0] n);
  begin hd=n<4'd10 ? 8'h30+{4'b0,n}:8'h41+{4'b0,n}-8'd10;end
 endfunction
 function [47:0] hx(input [23:0] n);
  begin hx={hd(n[23:20]),hd(n[19:16]),hd(n[15:12]),hd(n[11:8]),hd(n[7:4]),hd(n[3:0])};end
 endfunction
 uart #(.freq_hz(22500000),.baud(115200),.FRACTIONAL_BAUD(1)) uart0(
 .clk(clk),.reset(!resetn),.uart_rxd(1'b1),.uart_txd(tx),.rx_data(),.rx_avail(),.rx_error(),.rx_ack(1'b0),
 .tx_data(tx_data),.tx_wr(tx_wr),.tx_busy(tx_busy));
 always @(posedge clk)begin
  if(!resetn)begin state<=0;message<=0;length<=0;position<=0;tx_wr<=0;tx_data<=0;end
  else begin
   tx_wr<=0;
   case(state)
    0:if(start)begin
     state<=1;position<=0;
     case(event_code)
      0:begin message<="BOOT FLASH START\n";length<=17;end
      1:begin message<={"JEDEC: ",hx(value),value==24'hef4018 ? " OK\n":" ER\n"};length<=17;end
      2:begin message<="FLASH IMAGE MATCH\n";length<=18;end
      3:begin message<="FLASH PROGRAM VERIFIED\n";length<=23;end
      4:begin message<="BOOT FEMTO IRQ\n";length<=15;end
      default:begin message<={"BOOT FAIL ",hd(code[7:4]),hd(code[3:0])," ADDR=",hx(value),8'h0a};length<=25;end
     endcase
    end
    1:begin tx_data<=message[8*(length-position)-1 -:8];state<=2;end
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
