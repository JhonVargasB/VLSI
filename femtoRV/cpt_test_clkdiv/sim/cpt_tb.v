`timescale 1ns/1ps
module cpt_tb;
    parameter integer HALF_DIV=1;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0;
    reg [3:0] switches=4'hf;
    wire [7:0] segments;
    wire [3:0] digits,leds;
    cpt_test_clkdiv #(.CPU_HALF_DIV(HALF_DIV),.SCAN_CYCLES(5)) dut (
        .clk_50(clk),.reset_n(reset_n),.switch_n(switches),
        .segment_n(segments),.digit_n(digits),.led_n(leds)
    );
    integer bytes_seen=0,starts=0,executions=0;
    integer min_cycles=100000,max_cycles=0,cycles;
    time last_execution=0,last_clock=0;
    reg views_ok=0;
    integer selection;
    always @(posedge dut.cpu_clk) begin
        if(last_clock!=0 && $time-last_clock!=40*HALF_DIV)
            $fatal(1,"Divisor de reloj incorrecto");
        last_clock=$time;
        if(dut.reset_cpu_n) begin
            if(dut.cpu_memories.state==4) begin
                if(executions>0) begin
                    cycles=($time-last_execution)/(40*HALF_DIV);
                    if(cycles<min_cycles) min_cycles=cycles;
                    if(cycles>max_cycles) max_cycles=cycles;
                end
                last_execution=$time;
                executions=executions+1;
                if(dut.cpu_memories.pc==0) starts=starts+1;
                if(starts==3) begin
                    if(bytes_seen!=36 || !views_ok || min_cycles!=4 || max_cycles!=7 ||
                        dut.cpu_memories.sp !== 32'h10030 ||
                        dut.cpu_memories.CPU.mstatus !== 1 || dut.cpu_memories.CPU.mcause !== 0)
                        $fatal(1,"Fallo en texto, pila, CSR, vistas o ciclos %0d..%0d",min_cycles,max_cycles);
                    reset_n=0;
                    #1;
                    if(dut.cpu_clk !== 0 || dut.reset_cpu_n !== 0 || digits !== 4'hf)
                        $fatal(1,"Reset no se propaga a los tres bloques");
                    $display("PASS: DIV=%0d real, 4..7 ciclos/instruccion, 36 caracteres, pila/CSR, vistas y reset.",HALF_DIV);
                    $finish;
                end
            end
            if(dut.cpu_memories.cs_io && dut.cpu_memories.mem_addr[4:0]==8 && dut.cpu_memories.mem_wmask[0]) begin
                $display("CHAR %0d %02x",bytes_seen,dut.cpu_memories.mem_wdata[7:0]);
                bytes_seen=bytes_seen+1;
            end
        end
    end
    initial begin
        wait(dut.cpu_memories.last_character === 8'h48);
        for(selection=7;selection<=8;selection=selection+1) begin
            switches=~selection;
            repeat(3) @(negedge dut.cpu_clk);
            #1;
            if(dut.debug_value !== 16'h0048) $fatal(1,"No aparece H en vista %0d",selection);
        end
        views_ok=1;
    end
    initial begin
        repeat(10) @(negedge clk);
        reset_n=1;
        if($test$plusargs("waves")) begin
            $dumpfile("cpt_test_clkdiv.vcd");$dumpvars(0,cpt_tb);
        end
    end
    initial begin #20000000; $fatal(1,"Timeout cpt"); end
endmodule
