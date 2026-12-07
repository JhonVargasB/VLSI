// Tres bloques principales: divisor, CPU con memorias y display.
module cpt_test_clkdiv #(
    parameter integer CPU_HALF_DIV=3125000,
    parameter integer SCAN_CYCLES=12500,
    parameter PROGRAM_FILE="program_words.hex"
)(
    input wire clk_50,reset_n,
    input wire [3:0] switch_n,
    output wire [7:0] segment_n,
    output wire [3:0] digit_n,led_n
);
    wire cpu_clk,reset_fast_n,reset_cpu_n,instruction_toggle;
    wire [3:0] debug_select;
    wire [15:0] debug_value;
    CptClockDivider #(.HALF_DIV(CPU_HALF_DIV)) clock_divider (
        .clk_50(clk_50),.reset_n(reset_n),.clk_cpu(cpu_clk),
        .reset_fast_n(reset_fast_n),.reset_cpu_n(reset_cpu_n)
    );
    CptCpuMemories #(.PROGRAM_FILE(PROGRAM_FILE)) cpu_memories (
        .clk(cpu_clk),.resetn(reset_cpu_n),.debug_select(debug_select),
        .debug_value(debug_value),.instruction_toggle(instruction_toggle)
    );
    CptDisplay #(.SCAN_CYCLES(SCAN_CYCLES)) display (
        .clk(clk_50),.resetn(reset_fast_n),.switch_n(switch_n),
        .value(debug_value),.debug_select(debug_select),
        .segment_n(segment_n),.digit_n(digit_n)
    );
    assign led_n={1'b1,~cpu_clk,~instruction_toggle,~reset_cpu_n};
endmodule
