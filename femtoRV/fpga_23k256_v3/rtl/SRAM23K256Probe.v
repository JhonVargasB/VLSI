// Autonomous pre-CPU configuration and destructive SRAM test.
// Two full-capacity patterns, plus sequential page and 7FFF->0000 crossings.
module SRAM23K256Probe #(
 parameter HALF_DIV=16,parameter BOOT_CYCLES=22500000,
 parameter WORDS=8192,parameter REPEAT_REPORT=0
)(input clk,input resetn,input miso,output cs_n,output sck,output mosi,output tx,
 output reg done,output reg failed,output reg [7:0] error_code,
 output reg [15:0] failure_address,output [7:0] debug_state);
 localparam BOOT=0,CONFIG=1,STATUS=2,CHECK_STATUS=3,CROSS_WRITE=4,CROSS_READ=5,
 CHECK_CROSS=6,WRITE_WORD=7,NEXT_WRITE=8,READ_WORD=9,CHECK_WORD=10,
 FINISH=11,HOLD=12,FAIL=13,HALT=14,SPI_BUSY=240,SPI_DONE=241,LOG_BUSY=242,LOG_DONE=243;
 reg [7:0] state,spi_return,log_return,command;
 reg [15:0] address,index;
 reg [31:0] payload,boot_timer,repeat_timer;
 reg start,log_start,second_pattern,cross_last;
 reg [2:0] event_code;
 wire spi_busy,valid,report_busy;
 wire [31:0] data;
 wire [15:0] current_address=index<<2;
 wire [31:0] pattern=32'ha55a3cc3^{current_address,~current_address}^{32{second_pattern}};
 wire [15:0] cross_address=cross_last ? 16'h7ffe:16'h001e;
 wire [31:0] cross_pattern=cross_last ? 32'h2468ace0:32'h13579bdf;
 assign debug_state=state;
 SRAM23K256SPI #(.HALF_DIV(HALF_DIV)) engine(.clk(clk),.resetn(resetn),.start(start),
 .command(command),.address(address),.tx_data(payload),.miso(miso),
 .cs_n(cs_n),.sck(sck),.mosi(mosi),.busy(spi_busy),.valid(valid),.data(data));
 SRAM23K256Reporter reporter(.clk(clk),.resetn(resetn),.start(log_start),
 .event_code(event_code),.error(error_code),.address(failure_address),.tx(tx),.busy(report_busy));
 task issue(input [7:0] cmd,input [15:0] addr,input [31:0] val,input [7:0] ret);
  begin command<=cmd;address<=addr;payload<=val;spi_return<=ret;start<=1;state<=SPI_BUSY;end
 endtask
 task emit(input [2:0] event_id,input [7:0] ret);
  begin event_code<=event_id;log_return<=ret;log_start<=1;state<=LOG_BUSY;end
 endtask
 task fail(input [7:0] code,input [15:0] addr);
  begin failed<=1;error_code<=code;failure_address<=addr;state<=FAIL;end
 endtask
 always @(posedge clk)begin
  if(!resetn)begin
   state<=BOOT;spi_return<=0;log_return<=0;command<=0;address<=0;index<=0;
   payload<=0;boot_timer<=0;repeat_timer<=0;start<=0;log_start<=0;
   second_pattern<=0;cross_last<=0;event_code<=0;done<=0;failed<=0;
   error_code<=0;failure_address<=0;
  end else begin
   start<=0;log_start<=0;
   case(state)
    BOOT:if(boot_timer==BOOT_CYCLES-1)emit(0,CONFIG);else boot_timer<=boot_timer+1'b1;
    CONFIG:issue(8'h01,0,32'h40,STATUS);
    STATUS:issue(8'h05,0,0,CHECK_STATUS);
    CHECK_STATUS:if(data[7:0]===8'h40)emit(1,CROSS_WRITE);else fail(1,0);
    CROSS_WRITE:issue(8'h02,cross_address,cross_pattern,CROSS_READ);
    CROSS_READ:issue(8'h03,cross_address,0,CHECK_CROSS);
    CHECK_CROSS:if(data!==cross_pattern)fail(2,cross_address);
     else if(!cross_last)begin cross_last<=1;state<=CROSS_WRITE;end
     else begin index<=0;emit(2,WRITE_WORD);end
    WRITE_WORD:issue(8'h02,current_address,pattern,NEXT_WRITE);
    NEXT_WRITE:if(index==WORDS-1)begin index<=0;state<=READ_WORD;end
     else begin index<=index+1'b1;state<=WRITE_WORD;end
    READ_WORD:issue(8'h03,current_address,0,CHECK_WORD);
    CHECK_WORD:if(data!==pattern)fail(second_pattern ? 4:3,current_address);
     else if(index==WORDS-1)begin
      index<=0;
      if(second_pattern)emit(4,FINISH);
      else begin second_pattern<=1;emit(3,WRITE_WORD);end
     end else begin index<=index+1'b1;state<=READ_WORD;end
    FINISH:emit(5,HOLD);
    HOLD:begin
     done<=1;
     if(REPEAT_REPORT)begin
      if(repeat_timer==22500000-1)begin repeat_timer<=0;emit(5,HOLD);end
      else repeat_timer<=repeat_timer+1'b1;
     end
    end
    FAIL:emit(6,HALT);
    HALT:begin end
    SPI_BUSY:if(spi_busy)state<=SPI_DONE;
    SPI_DONE:if(valid)state<=spi_return;
    LOG_BUSY:if(report_busy)state<=LOG_DONE;
    LOG_DONE:if(!report_busy)state<=log_return;
    default:fail(8'hff,0);
   endcase
  end
 end
endmodule
