module femto_flash_irq_top #(
 parameter IMAGE_BLOCKS=16,parameter IMAGE_FILE="firmware_blocks.hex",parameter SPI_CLK_DIV=2,
 parameter LOADER_HALF_DIV=16,parameter BOOT_CYCLES=22500000
)(input wire clk_50,input wire reset_n,input wire [3:0] switch_n,
 input wire uart_rx,output wire uart_tx,output wire debug_clk,
 output wire [7:0] segment_n,output wire [3:0] digit_n,output wire [3:0] led_n,
 output wire spi_cs_flash_n,
 output wire spi_sck,output wire spi_mosi,input wire spi_miso);
 wire clk,locked,resetn,boot_done,boot_failed,cpu_resetn;
 wire [7:0] boot_error,boot_state;
 wire boot_cs,boot_sck,boot_mosi,boot_tx,cpu_cs,cpu_sck,cpu_mosi,cpu_tx;
 wire [15:0] cpu_debug;
 wire [31:0] sum,irq_count,calculation_done;
 reg [4:0] divider;
 reg [15:0] display_sample;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
 reg [3:0] switch_meta,switch_sync;
 Clock22m5 clock_source(.clk_50(clk_50),.resetn(reset_n),.clk_22m5(clk),.locked(locked));
 ResetSynchronizer reset_system(.clk(clk),.external_resetn(reset_n & locked),.resetn(resetn));
 assign cpu_resetn=resetn && boot_done && !boot_failed;
 always @(posedge clk)begin
  if(!resetn)begin divider<=0;switch_meta<=0;switch_sync<=0;display_sample<=0;end
  else begin
   divider<=divider+1'b1;switch_meta<=~switch_n;switch_sync<=switch_meta;
   display_sample<=boot_failed ? {8'he0,boot_error}:boot_done ? cpu_debug:{8'hb0,boot_state};
  end
 end
 assign debug_clk=divider[4];

 assign spi_cs_flash_n=boot_done ? cpu_cs:boot_cs;
 assign spi_sck=boot_done ? cpu_sck:boot_sck;
 assign spi_mosi=boot_done ? cpu_mosi:boot_mosi;
 assign uart_tx=boot_done ? cpu_tx:boot_tx;
 FlashFirmwareLoader #(.BLOCKS(IMAGE_BLOCKS),.INIT_FILE(IMAGE_FILE),.HALF_DIV(LOADER_HALF_DIV),.BOOT_CYCLES(BOOT_CYCLES)) loader(
 .clk(clk),.resetn(resetn),.miso(spi_miso),.cs_n(boot_cs),.sck(boot_sck),.mosi(boot_mosi),.tx(boot_tx),
 .done(boot_done),.failed(boot_failed),.error_code(boot_error),.debug_state(boot_state));
 FemtoFlashSoc #(.SPI_CLK_DIV(SPI_CLK_DIV)) soc(.clk(clk),.resetn(cpu_resetn),.external_irq(switch_sync[3]),.uart_rx(uart_rx),
 .spi_miso(spi_miso),.spi_mosi(cpu_mosi),.spi_sck(cpu_sck),.spi_cs_n(cpu_cs),.uart_tx(cpu_tx),
 .debug_select(switch_sync),.debug_value(cpu_debug),.debug_sum(sum),.debug_irq_count(irq_count),.debug_done(calculation_done),
 .debug_uart_irq(),.debug_external_irq(),.debug_irq_request());
 SevenSegmentDisplay display(.clk(clk),.resetn(resetn),.value(display_sample),.segment_n(segment_n),.digit_n(digit_n));
 UartActivityLED #(.HOLD_CYCLES(2250000)) tx_activity(.clk(clk),.resetn(resetn),.txd(uart_tx),.led_n(led_n[1]));
 assign led_n[0]=~cpu_resetn;
 assign led_n[2]=~(cpu_resetn && calculation_done==1);
 assign led_n[3]=~(boot_failed || (cpu_resetn && calculation_done==2));
endmodule
