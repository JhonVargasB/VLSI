`timescale 1ns/1ps
// Cyclone IV PLL: 50 MHz reference -> 22.5 MHz CPU/UART clock.
module Clock22m5(input wire clk_50, input wire resetn,
                output wire clk_22m5, output wire locked);
`ifdef SIM_CLOCK_22M5
    // Ideal functional model only. Physical PLL is checked by Quartus fitting.
    reg sim_clk=0, sim_locked=0;
    integer lock_cycles=0;
    always #(200.0/9.0) sim_clk=~sim_clk;
    always @(posedge clk_50) begin
        if(!resetn) begin lock_cycles<=0; sim_locked<=0; end
        else if(lock_cycles==15) sim_locked<=1;
        else lock_cycles<=lock_cycles+1;
    end
    assign clk_22m5=sim_clk;
    assign locked=sim_locked;
`else
    wire [4:0] pll_clocks;
    altpll #(
        .intended_device_family("Cyclone IV E"),
        .operation_mode("NORMAL"), .compensate_clock("CLK0"),
        .inclk0_input_frequency(20000),
        .clk0_multiply_by(9), .clk0_divide_by(20),
        .clk0_duty_cycle(50), .clk0_phase_shift("0"),
        .width_clock(5), .pll_type("AUTO"),
        .port_inclk0("PORT_USED"), .port_inclk1("PORT_UNUSED"),
        .port_areset("PORT_USED"), .port_locked("PORT_USED"),
        .port_clk0("PORT_USED")
    ) pll (
        .inclk({1'b0,clk_50}), .areset(~resetn),
        .pllena(1'b1), .pfdena(1'b1), .clkena(6'b111111),
        .extclkena(4'b1111), .clk(pll_clocks), .locked(locked)
    );
    assign clk_22m5=pll_clocks[0];
`endif
endmodule
