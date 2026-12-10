// Dedicated Flash programmer: no CPU and no SRAM transactions.
module flash_programmer_top #(
 parameter IMAGE_BLOCKS=16,parameter IMAGE_FILE="firmware_blocks.hex",
 parameter HALF_DIV=16,parameter BOOT_CYCLES=22500000
)(input wire clk_50,input wire reset_n,input wire [3:0] switch_n,input wire uart_rx,
 output wire uart_tx,output wire debug_clk,output wire [7:0] segment_n,
 output wire [3:0] digit_n,output wire [3:0] led_n,
 output wire spi_cs_flash_n,output wire spi_cs_ram_n,
 output wire spi_sck,output wire spi_mosi,input wire spi_miso);
 wire clk,locked,resetn,done,failed;
 wire [7:0] error_code,state;
 reg [4:0] divider;
 reg [15:0] display_value;
 Clock22m5 clock_source(.clk_50(clk_50),.resetn(reset_n),.clk_22m5(clk),.locked(locked));
 ResetSynchronizer reset_system(.clk(clk),.external_resetn(reset_n & locked),.resetn(resetn));
 FlashFirmwareLoader #(.BLOCKS(IMAGE_BLOCKS),.INIT_FILE(IMAGE_FILE),.HALF_DIV(HALF_DIV),.BOOT_CYCLES(BOOT_CYCLES)) loader(
 .clk(clk),.resetn(resetn),.miso(spi_miso),.cs_n(spi_cs_flash_n),.sck(spi_sck),.mosi(spi_mosi),
 .tx(uart_tx),.done(done),.failed(failed),.error_code(error_code),.debug_state(state));
 assign spi_cs_ram_n=1'b1;
 always @(posedge clk)begin
  if(!resetn)begin divider<=0;display_value<=0;end
  else begin divider<=divider+1'b1;display_value<=failed ? {8'he0,error_code}:done ? 16'h600d:{8'hb0,state};end
 end
 assign debug_clk=divider[4];
 SevenSegmentDisplay display(.clk(clk),.resetn(resetn),.value(display_value),.segment_n(segment_n),.digit_n(digit_n));
 UartActivityLED #(.HOLD_CYCLES(2250000)) activity(.clk(clk),.resetn(resetn),.txd(uart_tx),.led_n(led_n[1]));
 assign led_n[0]=~resetn;
 assign led_n[2]=~done;
 assign led_n[3]=~failed;
endmodule
