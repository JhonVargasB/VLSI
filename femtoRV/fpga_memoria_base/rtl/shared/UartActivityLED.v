// LED activo en bajo: indica cualquier nivel bajo observado en TXD.
// Prolonga la indicacion tras el ultimo bit bajo; no modifica UART_TXD.
module UartActivityLED #(
    parameter integer HOLD_CYCLES = 5000000 // 100 ms con clk=50 MHz
)(
    input wire clk,
    input wire resetn,
    input wire txd,
    output wire led_n
);
    localparam integer WIDTH = (HOLD_CYCLES < 2) ? 1 : $clog2(HOLD_CYCLES+1);
    reg [WIDTH-1:0] counter;
    always @(posedge clk or negedge resetn) begin
        if (!resetn)
            counter <= 0;
        else if (!txd)
            counter <= HOLD_CYCLES;
        else if (counter != 0)
            counter <= counter - 1'b1;
    end
    assign led_n = (counter == 0);
endmodule
