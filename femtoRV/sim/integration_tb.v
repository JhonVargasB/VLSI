`timescale 1ns/1ps
module integration_tb;
  reg clk=0, resetn=0, external_irq=0;
  always #5 clk=~clk;
  wire mosi,sck,flash_cs,ram_cs,tx,led,busy,debug_ram;
  tri miso;
  femto dut(.clk(clk),.resetn(resetn),.interrupt_request(external_irq),
    .spi_mosi(mosi),.spi_sck(sck),.spi_cs_flash_n(flash_cs),
    .spi_cs_ram_n(ram_cs),.spi_miso(miso),.TXD(tx),.RXD(1'b1),
    .LEDS(led),.mem_busy_debug(busy),.debug_out(debug_ram));
  spi_memory flash(flash_cs,sck,mosi,miso);
  spi_memory ram(ram_cs,sck,mosi,miso);
  wire [31:0] ra_x1=dut.CPU.registerFile[1];
  wire [31:0] sp_x2=dut.CPU.registerFile[2];
  wire [31:0] t0_x5=dut.CPU.registerFile[5];
  wire [31:0] t1_x6=dut.CPU.registerFile[6];
  wire [31:0] t2_x7=dut.CPU.registerFile[7];
  wire [31:0] a0_x10=dut.CPU.registerFile[10];
  wire [31:0] s2_x18=dut.CPU.registerFile[18];
  integer irq_count=0, external_count=0, accepted=0, chars=0;
  integer i;
  reg [7:0] received;
  reg previous_uart_irq=0;
  // Legacy UART divider: 27MHz / 115200 / 16 = 14, reload gives 13.
  localparam BIT_CYCLES=16*(27000000/115200/16-1);
  always @(posedge clk) if(resetn) begin
    if(!flash_cs && !ram_cs) $fatal(1,"Both SPI devices selected");
    if(dut.uart_irq) begin
      irq_count=irq_count+1;
      if(dut.per_uart.tx_busy || previous_uart_irq)
        $fatal(1,"UART IRQ must be a single completion pulse");
    end
    previous_uart_irq=dut.uart_irq;
    if(dut.external_irq_pulse) external_count=external_count+1;
    if(dut.CPU.interrupt_accepted) accepted=accepted+1;
  end
  initial forever begin
    @(negedge tx);
    repeat(BIT_CYCLES/2) @(posedge clk);
    if(tx!==0) $fatal(1,"UART start bit");
    for(i=0;i<8;i=i+1) begin
      repeat(BIT_CYCLES) @(posedge clk);
      received[i]=tx;
    end
    repeat(BIT_CYCLES) @(posedge clk);
    if(tx!==1) $fatal(1,"UART stop bit");
    if(received !== (chars==0 ? 8'h48 : 8'h49))
      $fatal(1,"Wrong UART byte %h at %0d",received,chars);
    chars=chars+1;
    if(chars>2) $fatal(1,"Unexpected extra UART transmission");
  end
  initial begin
    $readmemh("programa.hex",flash.memory);
    $dumpfile("integration.vcd");
    $dumpvars(0,integration_tb.dut);
    $dumpvars(0,ra_x1,sp_x2,t0_x5,t1_x6,t2_x7,a0_x10,s2_x18);
    repeat(5) @(negedge clk);
    resetn=1;
    wait(irq_count==2);
    wait(dut.CPU.registerFile[18]===32'd2);
    wait(dut.CPU.mcause==0);
    // A held external request must produce one pulse, not an interrupt storm.
    @(negedge clk); external_irq=1;
    wait(dut.CPU.registerFile[18]===32'd3);
    repeat(3000) @(negedge clk);
    if(external_count!=1 || accepted!=3 || irq_count!=2 || chars!=2)
      $fatal(1,"IRQ totals ext=%0d accepted=%0d uart=%0d chars=%0d",external_count,accepted,irq_count,chars);
    external_irq=0;
    repeat(8) @(negedge clk);
    external_irq=1;
    wait(dut.CPU.registerFile[18]===32'd4);
    wait(dut.CPU.mcause==0);
    repeat(20) @(negedge clk);
    if(accepted!=4 || external_count!=2) $fatal(1,"External IRQ did not rearm");
    if(dut.CPU.registerFile[2]!==32'h20000) $fatal(1,"Stack pointer not restored");
    $display("PASS: shared SPI Flash/RAM, UART HI, 2 TX IRQs, 2 external IRQs, ISR stack and mret");
    $finish;
  end
  initial begin #10000000; $fatal(1,"Integration timeout"); end
endmodule
