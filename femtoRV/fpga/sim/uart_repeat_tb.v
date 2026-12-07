`timescale 1ns/1ps
module uart_repeat_tb;
    parameter integer FRAMES=2;
    parameter integer CHECK_LONG_DELAY=0;
    reg clk=0;
    always #10 clk=~clk;
    reg resetn=0;
    wire tx;
    fpga_top dut (.clk_50(clk), .reset_n(resetn), .switch_n(4'hf),
                  .uart_rx(1'b1), .uart_tx(tx), .segment_n(), .digit_n(), .led_n());
    integer count, bit_index;
    reg [7:0] value;
    initial begin
        repeat(10) @(negedge clk);
        resetn=1;
    end
    initial begin
        for (count=0; count<30*FRAMES; count=count+1) begin
            @(negedge tx);
            #4340;
            if (tx !== 0) $fatal(1,"UART: inicio incorrecto");
            if (dut.led_n[1] !== 0) $fatal(1,"LED2 no indica actividad TX");
            for (bit_index=0; bit_index<8; bit_index=bit_index+1) begin
                #8681; value[bit_index]=tx;
            end
            #8681;
            if (tx !== 1) $fatal(1,"UART: parada incorrecta");
            $display("UART_BYTE %0d %02x",count,value);
        end
        if (CHECK_LONG_DELAY) begin
            #20000;
            if ((^dut.soc.CPU.registerFile[9]) === 1'bx ||
                dut.soc.CPU.registerFile[9] > 3000000 ||
                dut.soc.CPU.registerFile[9] < 2999900 ||
                dut.soc.cpu_sp !== 32'h11000)
                $fatal(1,"El programa no entra al retardo con pila restaurada");
        end
        $display("PASS: %0d mensaje(s) UART 115200 8N1; retardo hardware=%0d.",FRAMES,CHECK_LONG_DELAY);
        $finish;
    end
    initial begin #20000000; $fatal(1,"Timeout UART repetida"); end
endmodule
