module FlashFirmwareLoader #(
 parameter BLOCKS=16,parameter INIT_FILE="firmware_blocks.hex",
 parameter HALF_DIV=16,parameter BOOT_CYCLES=22500000,parameter TIMEOUT_CYCLES=45000000
)(input wire clk,input wire resetn,input wire miso,output wire cs_n,output wire sck,output wire mosi,
 output wire tx,output reg done,output reg failed,output reg [7:0] error_code,output wire [7:0] debug_state);
 localparam [7:0] BOOT=0,ID=1,ID_GOT=2,ID_CHECK=3,STATUS=4,STATUS_GOT=5;
 localparam [7:0] ROM_WAIT1=10,ROM_WAIT2=11,READ=12,COMPARE=13,WREN=14,WREN_GOT=15,WEL=16,MODIFY=17;
 localparam [7:0] POLL=18,POLL_GOT=19,NEXT_PROGRAM=20,BOOT_REPORT=21,DONE=22,FAIL_REPORT=23,HALT=24;
 localparam [7:0] SPI_BUSY=240,SPI_DONE=241,LOG_BUSY=242,LOG_DONE=243;
 reg [7:0] state,spi_return,log_return,block_index;
 reg [7:0] command;
 reg [23:0] address,id,failure_address;
 reg [127:0] payload;
 reg start,log_start,verify_pass,erasing,operation_running;
 reg [31:0] timer,boot_timer;
 reg [2:0] event_code;
 reg [23:0] log_value;
 wire busy,valid,report_busy;
 wire [127:0] data,image_data;
 assign debug_state=state;
 FirmwareImage #(.BLOCKS(BLOCKS),.INIT_FILE(INIT_FILE)) image(.clk(clk),.block_index(block_index),.data(image_data));
 FlashTestSPI #(.HALF_DIV(HALF_DIV)) reader(.clk(clk),.resetn(resetn),.start(start),.command(command),.address(address),
 .tx_data(payload),.miso(miso),.cs_n(cs_n),.sck(sck),.mosi(mosi),.busy(busy),.valid(valid),.data(data));
 BootReporter reporter(.clk(clk),.resetn(resetn),.start(log_start),.event_code(event_code),.value(log_value),.code(error_code),.tx(tx),.busy(report_busy));
 task issue(input [7:0] cmd,input [23:0] addr,input [127:0] val,input [7:0] ret);
  begin command<=cmd;address<=addr;payload<=val;spi_return<=ret;start<=1;state<=SPI_BUSY;end
 endtask
 task emit(input [2:0] ev,input [23:0] val,input [7:0] ret);
  begin event_code<=ev;log_value<=val;log_return<=ret;log_start<=1;state<=LOG_BUSY;end
 endtask
 task fail(input [7:0] code);
  begin failed<=1;error_code<=code;operation_running<=0;failure_address<={12'b0,block_index,4'b0};state<=FAIL_REPORT;end
 endtask
 always @(posedge clk)begin
  if(!resetn)begin
   state<=BOOT;spi_return<=0;log_return<=0;block_index<=0;command<=0;address<=0;id<=0;failure_address<=0;
   payload<=0;start<=0;log_start<=0;verify_pass<=0;erasing<=0;operation_running<=0;
   timer<=0;boot_timer<=0;event_code<=0;log_value<=0;done<=0;failed<=0;error_code<=0;
  end else begin
   start<=0;log_start<=0;
   if(operation_running)timer<=timer+1'b1;
   if(operation_running && timer>=TIMEOUT_CYCLES)fail(8'h03);
   else case(state)
    BOOT:if(boot_timer==BOOT_CYCLES-1)emit(0,0,ID);else boot_timer<=boot_timer+1'b1;
    ID:issue(8'h9f,0,0,ID_GOT);
    ID_GOT:begin id<=data[23:0];emit(1,data[23:0],ID_CHECK);end
    ID_CHECK:if(id==24'hef4018)begin operation_running<=1;timer<=0;state<=STATUS;end else fail(8'h01);
    STATUS:issue(8'h05,0,0,STATUS_GOT);
    STATUS_GOT:if(data[0]==0)begin operation_running<=0;state<=ROM_WAIT1;end else state<=STATUS;
    ROM_WAIT1:state<=ROM_WAIT2;
    ROM_WAIT2:state<=READ;
    READ:issue(8'h03,{12'b0,block_index,4'b0},0,COMPARE);
    COMPARE:if(data==image_data)begin
      if(block_index==BLOCKS-1)emit(verify_pass ? 3'd3:3'd2,0,BOOT_REPORT);
      else begin block_index<=block_index+1'b1;state<=ROM_WAIT1;end
     end else if(verify_pass)fail(8'h04);
     else begin erasing<=1;block_index<=0;state<=WREN;end
    WREN:issue(8'h06,0,0,WREN_GOT);
    WREN_GOT:issue(8'h05,0,0,WEL);
    WEL:if(data[1]==1)state<=MODIFY;else fail(8'h02);
    MODIFY:begin operation_running<=1;timer<=0;
      issue(erasing ? 8'h20:8'h02,erasing ? 24'b0:{12'b0,block_index,4'b0},image_data,POLL);
     end
    POLL:issue(8'h05,0,0,POLL_GOT);
    POLL_GOT:if(data[0]==0)begin operation_running<=0;state<=NEXT_PROGRAM;end else state<=POLL;
    NEXT_PROGRAM:if(erasing)begin erasing<=0;block_index<=0;state<=WREN;end
     else if(block_index==BLOCKS-1)begin block_index<=0;verify_pass<=1;state<=ROM_WAIT1;end
     else begin block_index<=block_index+1'b1;state<=WREN;end
    BOOT_REPORT:emit(4,0,DONE);
    DONE:done<=1;
    FAIL_REPORT:emit(5,failure_address,HALT);
    HALT:begin end
    SPI_BUSY:if(busy)state<=SPI_DONE;
    SPI_DONE:if(valid)state<=spi_return;
    LOG_BUSY:if(report_busy)state<=LOG_DONE;
    LOG_DONE:if(!report_busy)state<=log_return;
    default:fail(8'hff);
   endcase
  end
 end
endmodule
