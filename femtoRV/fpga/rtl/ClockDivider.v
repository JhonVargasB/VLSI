// Reloj registrado: f_out = f_in / (2 * HALF_DIV).
// HALF_DIV se fija al compilar; no se multiplexan relojes con switches.
module ClockDivider #(
    parameter integer HALF_DIV = 1
)(
    input wire clk,
    input wire resetn,
    output reg clk_out
);
    localparam integer WIDTH = (HALF_DIV <= 1) ? 1 : $clog2(HALF_DIV);
    reg [WIDTH-1:0] counter;
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            counter <= 0;
            clk_out <= 0;
        end else if (counter == HALF_DIV - 1) begin
            counter <= 0;
            clk_out <= ~clk_out;
        end else begin
            counter <= counter + 1'b1;
        end
    end
endmodule
