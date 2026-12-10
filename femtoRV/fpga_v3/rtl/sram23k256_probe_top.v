module sram23k256_probe_top #(
 parameter HALF_DIV=16,parameter BOOT_CYCLES=22500000,parameter WORDS=8192
)(input clk_50,input reset_n,input [3:0] switch_n,input uart_rx,
 output uart_tx,output debug_clk,output [7:0] segment_n,
 output [3:0] digit_n,output [3:0] led_n,
 output spi_cs_flash_n,output spi_cs_ram_n,output spi_sck,output spi_mosi,input spi_miso);
 wire clk,locked,resetn,done,failed;
 wire [7:0] error_code,state;
 wire [15:0] failure_address;
 reg [4:0] divider;
 reg [15:0] display_value;
 Clock22m5 clock_source(.clk_50(clk_50),.resetn(reset_n),.clk_22m5(clk),.locked(locked));
 ResetSynchronizer reset_system(.clk(clk),.external_resetn(reset_n && locked),.resetn(resetn));
 SRAM23K256Probe #(.HALF_DIV(HALF_DIV),.BOOT_CYCLES(BOOT_CYCLES),.WORDS(WORDS),.REPEAT_REPORT(1)) probe(
 .clk(clk),.resetn(resetn),.miso(spi_miso),.cs_n(spi_cs_ram_n),.sck(spi_sck),.mosi(spi_mosi),.tx(uart_tx),
 .done(done),.failed(failed),.error_code(error_code),.failure_address(failure_address),.debug_state(state));
 assign spi_cs_flash_n=1'b1;
 always @(posedge clk)begin
  if(!resetn)begin divider<=0;display_value<=0;end
  else begin
   divider<=divider+1'b1;
   display_value<=failed ? {8'he0,error_code}:done ? 16'h600d:{8'hb2,state};
  end
 end
 assign debug_clk=divider[4];
 SevenSegmentDisplay display(.clk(clk),.resetn(resetn),.value(display_value),.segment_n(segment_n),.digit_n(digit_n));
 assign led_n[0]=~resetn;
 UartActivityLED #(.HOLD_CYCLES(2250000)) tx_activity(.clk(clk),.resetn(resetn),.txd(uart_tx),.led_n(led_n[1]));
 assign led_n[2]=~done;
 assign led_n[3]=~failed;
endmodule
