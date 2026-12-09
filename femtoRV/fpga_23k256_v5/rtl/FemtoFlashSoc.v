module FemtoFlashSoc #(parameter SPI_CLK_DIV=2)(
 input wire clk,input wire resetn,input wire external_irq,input wire uart_rx,
 input wire spi_miso,output wire spi_mosi,output wire spi_sck,output wire spi_cs_n,output wire spi_cs_ram_n,
 output wire uart_tx,input wire [3:0] debug_select,output reg [15:0] debug_value,
 output wire [31:0] debug_sum,debug_irq_count,debug_done,
 output wire debug_uart_irq,debug_external_irq,debug_irq_request);
 wire [31:0] address,wdata,rdata,flash_data,uart_data;
 wire [3:0] wmask;
 wire [5:0] state;
 wire rstrb,flash_busy;
 wire cs_flash=address[31:16]==16'h0000;
 wire cs_ram=address[31:16]==16'h0001;
 wire cs_external=address[31:16]==16'h0002;
 wire cs_variables=address[31:16]==16'h0041;
 wire [31:0] stack_data,variable_data;
 wire cs_uart=address[31:16]==16'h0040;
 wire [31:0] pc,a0,sp,ra,t0,t1,t2,s0,s1;
 reg [31:0] last_result,previous_done;
 assign debug_sum=last_result;
 always @(posedge clk)begin
  if(!resetn)begin last_result<=0;previous_done<=0;end
  else begin
   previous_done<=debug_done;
   if(debug_done==1 && previous_done!=1)last_result<=s1;
  end
 end
 reg irq_meta,irq_sync,irq_previous;
 wire uart_irq;
 wire external_pulse=resetn && irq_sync && !irq_previous;
 wire cpu_irq=uart_irq | external_pulse;
 assign debug_uart_irq=uart_irq;
 assign debug_external_irq=external_pulse;
 assign debug_irq_request=cpu_irq;
 always @(posedge clk)begin
  if(!resetn)begin irq_meta<=0;irq_sync<=0;irq_previous<=0;end
  else begin irq_meta<=external_irq;irq_sync<=irq_meta;irq_previous<=irq_sync;end
 end
 assign rdata=(cs_flash || cs_external) ? flash_data:cs_ram ? stack_data:cs_variables ? variable_data:cs_uart ? uart_data:32'b0;
 FemtoRV32 CPU(.clk(clk),.reset(resetn),.interrupt_request(cpu_irq),
  .mem_addr(address),.mem_wdata(wdata),.mem_wmask(wmask),.mem_rstrb(rstrb),.mem_rdata(rdata),
  .mem_rbusy(flash_busy),.mem_wbusy(flash_busy),
  .debug_pc(pc),.debug_state(state),.debug_a0(a0),.debug_sp(sp),.debug_ra(ra),
  .debug_t0(t0),.debug_t1(t1),.debug_t2(t2),.debug_s0(s0),
  .debug_s1(s1),.debug_s2(debug_irq_count),.debug_s4(debug_done));
 UnifiedSPI23K256 #(.CLK_DIV(SPI_CLK_DIV)) spi_ctrl(
  .clk(clk),.resetn(resetn),.cs_flash(cs_flash),.cs_ram(cs_external),
  .mem_addr(address),.mem_wdata(wdata),.mem_wmask(wmask),.mem_rstrb(rstrb),
  .mem_rdata(flash_data),.mem_busy(flash_busy),
  .spi_cs_flash_n(spi_cs_n),.spi_cs_ram_n(spi_cs_ram_n),.spi_sck(spi_sck),.spi_mosi(spi_mosi),.spi_miso(spi_miso));
 SmallDataMemories #(.V5(1)) data_mem(.clk(clk),.resetn(resetn),.address(address),.wdata(wdata),.wmask(wmask),.rstrb(rstrb),.stack_data(stack_data),.variable_data(variable_data));
 peripheral_uart_rx_tx_irq #(.clk_freq(22500000),.baud(115200)) per_uart(
  .clk(clk),.rst(!resetn),.d_in(wdata[7:0]),.cs(cs_uart),.addr(address[4:0]),.wr(wmask[0]),
  .d_out(uart_data),.uart_tx(uart_tx),.uart_rx(uart_rx),.irq(uart_irq),.ledout());
 always @*case(debug_select)
  0:debug_value=pc[15:0];1:debug_value=pc[31:16];2:debug_value=address[15:0];3:debug_value=address[31:16];
  4:debug_value=rdata[15:0];5:debug_value=rdata[31:16];6:debug_value=wdata[15:0];7:debug_value=debug_sum[15:0];
  8:debug_value=a0[15:0];9:debug_value=debug_irq_count[15:0];10:debug_value=sp[15:0];11:debug_value=ra[15:0];
  12:debug_value=t0[15:0];13:debug_value=t1[15:0];14:debug_value=t2[15:0];
  default:debug_value={2'b0,cs_uart,cs_ram,cs_flash,wmask,rstrb,state};
 endcase
endmodule
