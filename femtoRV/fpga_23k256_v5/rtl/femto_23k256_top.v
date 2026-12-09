module femto_23k256_top #(
 parameter SPI_CLK_DIV=2,
 parameter RAM_HALF_DIV=16,parameter RAM_WORDS=8192
)(input wire clk_50,input wire reset_n,input wire [3:0] switch_n,
 input wire uart_rx,output wire uart_tx,output wire debug_clk,
 output wire [7:0] segment_n,output wire [3:0] digit_n,output wire [3:0] led_n,
 output wire spi_cs_flash_n,output wire spi_cs_ram_n,
 output wire spi_sck,output wire spi_mosi,input wire spi_miso);
 wire clk,locked,resetn,cpu_resetn,ram_done,ram_failed;
 wire [7:0] ram_error,ram_state;
 wire [15:0] ram_failure_address;
 wire ram_cs,ram_sck,ram_mosi,ram_tx,cpu_ram_cs;
 wire cpu_cs,cpu_sck,cpu_mosi,cpu_tx;
 wire [15:0] cpu_debug;
 wire [31:0] sum,irq_count,calculation_done;
 reg [4:0] divider;
 reg [15:0] display_sample;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
 reg [3:0] switch_meta,switch_sync;
 Clock22m5 clock_source(.clk_50(clk_50),.resetn(reset_n),.clk_22m5(clk),.locked(locked));
 ResetSynchronizer reset_system(.clk(clk),.external_resetn(reset_n & locked),.resetn(resetn));
 assign cpu_resetn=resetn && ram_done && !ram_failed;
 always @(posedge clk)begin
  if(!resetn)begin divider<=0;switch_meta<=0;switch_sync<=0;display_sample<=0;end
  else begin
   divider<=divider+1'b1;switch_meta<=~switch_n;switch_sync<=switch_meta;
   display_sample<=ram_failed ? {8'he1,ram_error}:cpu_resetn ? cpu_debug:{8'hb2,ram_state};
  end
 end
 assign debug_clk=divider[4];

 assign spi_cs_flash_n=ram_done ? cpu_cs:1'b1;
 assign spi_cs_ram_n=ram_done ? cpu_ram_cs:ram_cs;
 assign spi_sck=ram_done ? cpu_sck:ram_sck;
 assign spi_mosi=ram_done ? cpu_mosi:ram_mosi;
 assign uart_tx=ram_done ? cpu_tx:ram_tx;
 SRAM23K256Probe #(.HALF_DIV(RAM_HALF_DIV),.BOOT_CYCLES(1),.WORDS(RAM_WORDS)) ram_probe(
 .clk(clk),.resetn(resetn),.miso(spi_miso),
 .cs_n(ram_cs),.sck(ram_sck),.mosi(ram_mosi),.tx(ram_tx),.done(ram_done),.failed(ram_failed),
 .error_code(ram_error),.failure_address(ram_failure_address),.debug_state(ram_state));
 FemtoFlashSoc #(.SPI_CLK_DIV(SPI_CLK_DIV)) soc(.clk(clk),.resetn(cpu_resetn),.external_irq(switch_sync[3]),.uart_rx(uart_rx),
 .spi_miso(spi_miso),.spi_mosi(cpu_mosi),.spi_sck(cpu_sck),.spi_cs_n(cpu_cs),.spi_cs_ram_n(cpu_ram_cs),.uart_tx(cpu_tx),
 .debug_select(switch_sync),.debug_value(cpu_debug),.debug_sum(sum),.debug_irq_count(irq_count),.debug_done(calculation_done),
 .debug_uart_irq(),.debug_external_irq(),.debug_irq_request());
 SevenSegmentDisplay display(.clk(clk),.resetn(resetn),.value(display_sample),.segment_n(segment_n),.digit_n(digit_n));
 UartActivityLED #(.HOLD_CYCLES(2250000)) tx_activity(.clk(clk),.resetn(resetn),.txd(uart_tx),.led_n(led_n[1]));
 assign led_n[0]=~cpu_resetn;
 assign led_n[2]=~(cpu_resetn && calculation_done==1);
 assign led_n[3]=~(ram_failed || (cpu_resetn && calculation_done==2));
endmodule
