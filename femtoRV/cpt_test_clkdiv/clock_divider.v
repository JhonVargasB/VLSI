// Bloque 1: reloj real para el CPU y liberacion de reset en cada dominio.
module CptClockDivider #(
    parameter integer HALF_DIV=3125000 // 50 MHz / (2*3125000) = 8 Hz
)(
    input wire clk_50,reset_n,
    output reg clk_cpu,
    output wire reset_fast_n,reset_cpu_n
);
    localparam integer WIDTH=(HALF_DIV<2)?1:$clog2(HALF_DIV);
    reg [WIDTH-1:0] counter;
    (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [2:0] fast_reset,cpu_reset;
    assign reset_fast_n=fast_reset[2];
    assign reset_cpu_n=cpu_reset[2];
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) fast_reset<=0;
        else fast_reset<={fast_reset[1:0],1'b1};
    end
    always @(posedge clk_50 or negedge reset_fast_n) begin
        if (!reset_fast_n) begin counter<=0;clk_cpu<=0;end
        else if (counter==HALF_DIV-1) begin counter<=0;clk_cpu<=~clk_cpu;end
        else counter<=counter+1'b1;
    end
    always @(posedge clk_cpu or negedge reset_fast_n) begin
        if (!reset_fast_n) cpu_reset<=0;
        else cpu_reset<={cpu_reset[1:0],1'b1};
    end
endmodule
