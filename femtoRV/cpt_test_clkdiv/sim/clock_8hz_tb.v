`timescale 1ns/1ps
module clock_8hz_tb;
    reg clk=0,reset_n=0;
    always #10 clk=~clk;
    wire slow,fast_reset,cpu_reset;
    time edge_time;
    CptClockDivider divider(clk,reset_n,slow,fast_reset,cpu_reset);
    initial begin
        repeat(5) @(negedge clk);reset_n=1;
        @(posedge slow);edge_time=$time;
        @(posedge slow);
        if($time-edge_time != 125000000) $fatal(1,"El reloj no es 8 Hz");
        if(cpu_reset !== 0) $fatal(1,"Liberacion prematura del reset CPU");
        @(posedge slow);#1;
        if(cpu_reset !== 1) $fatal(1,"Reset CPU no se libera tras tres flancos");
        #3 reset_n=0;#1;
        if(slow !== 0 || cpu_reset !== 0 || fast_reset !== 0)
            $fatal(1,"Reset asincrono del divisor incorrecto");
        $display("PASS: reloj real de 8 Hz desde 50 MHz, periodo 125 ms y reset.");
        $finish;
    end
    initial begin #400000000; $fatal(1,"Timeout reloj real"); end
endmodule
