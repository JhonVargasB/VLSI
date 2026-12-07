// Top físico RZ301 / Cyclone IV EP4CE10E22C8.
// CPU_HALF_DIV=1 -> 25 MHz. 2500000 -> 10 Hz para estudiar la ejecución.
module fpga_top #(
    parameter integer CPU_HALF_DIV = 1,
    parameter integer DISPLAY_SCAN_CYCLES = 12500,
    parameter PROGRAM_FILE = "program_words.hex"
)(
    input wire clk_50,
    input wire reset_n,
    input wire [3:0] switch_n,
    input wire uart_rx,
    output wire uart_tx,
    output wire [7:0] segment_n,
    output wire [3:0] digit_n,
    output wire [3:0] led_n
);
    wire resetn_50, resetn_cpu, cpu_clk;
    wire [15:0] debug_value;
    wire debug_busy, debug_uart_selected;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [3:0] switch_meta, switch_sync;
    reg [15:0] cpu_display_sample;
    reg [15:0] display_sample;

    ResetSynchronizer reset_board (
        .clk(clk_50), .external_resetn(reset_n), .resetn(resetn_50)
    );
    ClockDivider #(.HALF_DIV(CPU_HALF_DIV)) divider (
        .clk(clk_50), .resetn(resetn_50), .clk_out(cpu_clk)
    );
    ResetSynchronizer reset_system (
        .clk(cpu_clk), .external_resetn(resetn_50), .resetn(resetn_cpu)
    );

    // Resuelve las rutas de ALU/bus/multiplexor en el dominio del CPU (25 MHz).
    // La transferencia posterior a 50 MHz solo atraviesa registros.
    always @(posedge cpu_clk) begin
        if (!resetn_cpu)
            cpu_display_sample <= 0;
        else
            cpu_display_sample <= debug_value;
    end

    always @(posedge clk_50 or negedge resetn_50) begin
        if (!resetn_50) begin
            switch_meta <= 0;
            switch_sync <= 0;
            display_sample <= 0;
        end else begin
            // ON físico = 0; selección lógica = 1.
            switch_meta <= ~switch_n;
            switch_sync <= switch_meta;
            // El reloj del CPU deriva de clk_50 y se restringe en el SDC.
            display_sample <= cpu_display_sample;
        end
    end
    femto #(.PROGRAM_FILE(PROGRAM_FILE)) soc (
        .clk(cpu_clk), .resetn(resetn_cpu), .uart_rx(uart_rx), .uart_tx(uart_tx),
        .debug_select(switch_sync), .debug_value(debug_value),
        .debug_busy(debug_busy), .debug_uart_selected(debug_uart_selected)
    );
    SevenSegmentDisplay #(.SCAN_CYCLES(DISPLAY_SCAN_CYCLES)) display (
        .clk(clk_50), .resetn(resetn_50), .value(display_sample),
        .segment_n(segment_n), .digit_n(digit_n)
    );
    UartActivityLED uart_activity (
        .clk(clk_50), .resetn(resetn_50), .txd(uart_tx), .led_n(led_n[1])
    );
    assign led_n[0] = ~resetn_cpu;
    assign led_n[2] = ~debug_busy;
    assign led_n[3] = ~debug_uart_selected;
endmodule
