`timescale 1ns/1ps
module fpga_debug_tb;
    reg clk=0;
    always #10 clk=~clk;
    reg resetn=0;
    wire tx;
    wire [7:0] segments;
    wire [3:0] digits, leds;
    // Factor pequeño para acelerar la simulación del mismo divisor parametrizado.
    fpga_top #(.CPU_HALF_DIV(7), .DISPLAY_SCAN_CYCLES(5)) dut (
        .clk_50(clk), .reset_n(resetn), .switch_n(4'h3),
        .uart_rx(1'b1), .uart_tx(tx), .segment_n(segments), .digit_n(digits), .led_n(leds)
    );
    integer writes=0;
    always @(posedge dut.cpu_clk) begin
        if (dut.resetn_cpu && dut.soc.mem_wmask != 0) begin
            if (dut.soc.mem_addr !== 32'h10004 || dut.soc.mem_wmask !== 4'hf ||
                dut.soc.mem_wdata !== writes+1)
                $fatal(1,"Contador: direccion, mascara o dato incorrecto");
            writes=writes+1;
        end
    end
    initial begin
        repeat(10) @(negedge clk);
        resetn=1;
        wait(dut.soc.cpu_a0 === 32'd3);
        @(negedge dut.cpu_clk);
        if (writes !== 3 || dut.soc.cpu_t0 !== 3 || dut.soc.cpu_t1 !== 32'ha5a5 ||
            dut.soc.cpu_t2 !== 32'h10004 || dut.soc.cpu_sp !== 32'h11000 || tx !== 1)
            $fatal(1,"Contador de depuracion incorrecto");
        repeat(8) @(negedge clk);
        if (dut.debug_value !== 16'd3) $fatal(1,"Display no selecciona t0");
        $display("PASS: firmware de depuracion, contador en RAM, LW/SW y seleccion t0.");
        $finish;
    end
    initial begin #1000000; $fatal(1,"Timeout contador"); end
endmodule
