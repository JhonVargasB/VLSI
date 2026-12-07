// Top separado para estudiar uart_full_demo.S una instruccion por segundo.
module cpu_debug_top #(
    parameter integer STEP_CYCLES=25000000,
    parameter integer DISPLAY_SCAN_CYCLES=12500,
    parameter PROGRAM_FILE="program_words.hex"
)(
    input wire clk_50,reset_n,
    input wire [3:0] switch_n,
    input wire uart_rx,
    output wire uart_tx,
    output wire [7:0] segment_n,
    output wire [3:0] digit_n,led_n
);
    wire cpu_clk,resetn_50,resetn_cpu;
    wire [15:0] debug_value;
    wire step_indicator;
    reg [3:0] switch_meta,switch_sync;
    reg [15:0] cpu_display_sample,display_sample;
    assign uart_tx=1'b1; // Pin reservado, sin transmisor UART en esta variante.
    ResetSynchronizer reset_board(clk_50,reset_n,resetn_50);
    ClockDivider #(.HALF_DIV(1)) divider(clk_50,resetn_50,cpu_clk);
    ResetSynchronizer reset_system(cpu_clk,resetn_50,resetn_cpu);
    CpuStudySoC #(.STEP_CYCLES(STEP_CYCLES),.PROGRAM_FILE(PROGRAM_FILE)) soc (
        .clk(cpu_clk),.resetn(resetn_cpu),.debug_select(switch_sync),
        .debug_value(debug_value),.step_indicator(step_indicator)
    );
    always @(posedge cpu_clk) begin
        if (!resetn_cpu) cpu_display_sample<=0;
        else cpu_display_sample<=debug_value;
    end
    always @(posedge clk_50 or negedge resetn_50) begin
        if (!resetn_50) begin
            switch_meta<=0; switch_sync<=0; display_sample<=0;
        end else begin
            switch_meta<=~switch_n;
            switch_sync<=switch_meta;
            display_sample<=cpu_display_sample;
        end
    end
    SevenSegmentDisplay #(.SCAN_CYCLES(DISPLAY_SCAN_CYCLES)) display (
        .clk(clk_50),.resetn(resetn_50),.value(display_sample),
        .segment_n(segment_n),.digit_n(digit_n)
    );
    assign led_n={2'b11,~step_indicator,~resetn_cpu};
endmodule
