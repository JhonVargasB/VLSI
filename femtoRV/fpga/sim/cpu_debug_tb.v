`timescale 1ns/1ps
module cpu_debug_tb;
    parameter integer STEP_CYCLES=64;
    reg clk=0;
    always #10 clk=~clk;
    reg resetn=0;
    reg [3:0] switches=4'hf;
    wire tx;
    wire [7:0] segments;
    wire [3:0] digits,leds;
    cpu_debug_top #(.STEP_CYCLES(STEP_CYCLES),.DISPLAY_SCAN_CYCLES(5)) dut (
        .clk_50(clk),.reset_n(resetn),.switch_n(switches),.uart_rx(1'b1),
        .uart_tx(tx),.segment_n(segments),.digit_n(digits),.led_n(leds)
    );
    integer executions=0,starts=0,bytes_seen=0;
    integer minimum_cycles=1000000,maximum_cycles=0,elapsed_cycles;
    time previous_execution=0;
    reg [31:0] executed_pc,executed_word;
    reg views_checked=0;
    integer view;
    reg [3:0] selection;
    reg [15:0] expected_view;
    initial begin
        if (STEP_CYCLES>1) begin
            wait(dut.soc.last_character === 8'h48);
            @(negedge clk);
            for (view=0;view<5;view=view+1) begin
                case(view)
                    0: begin selection=0; expected_view=dut.soc.last_pc[15:0]; end
                    1: begin selection=3; expected_view=dut.soc.last_instruction[15:0]; end
                    2: begin selection=4; expected_view=dut.soc.last_instruction[31:16]; end
                    3: begin selection=7; expected_view=16'h0048; end
                    4: begin selection=8; expected_view=16'h0048; end
                endcase
                switches=~selection;
                repeat(10) @(negedge clk);
                if (dut.display_sample !== expected_view)
                    $fatal(1,"Vista %h: esperado %h, recibido %h",selection,expected_view,dut.display_sample);
            end
        end
        views_checked=1;
    end
    always @(posedge dut.cpu_clk) begin
        if (dut.resetn_cpu) begin
            if (dut.soc.execute) begin
                if (STEP_CYCLES>1 && executions>0 && $time-previous_execution != STEP_CYCLES*40)
                    $fatal(1,"Intervalo entre instrucciones: %0t, esperado %0d ns",$time-previous_execution,STEP_CYCLES*40);
                if (executions>0) begin
                    elapsed_cycles=($time-previous_execution)/40;
                    if (elapsed_cycles<minimum_cycles) minimum_cycles=elapsed_cycles;
                    if (elapsed_cycles>maximum_cycles) maximum_cycles=elapsed_cycles;
                end
                if (STEP_CYCLES==1 && dut.soc.program_mem.countdown !== 0)
                    $fatal(1,"Existe una espera artificial en modo normal");
                previous_execution=$time;
                executions=executions+1;
                executed_pc=dut.soc.cpu_pc;
                executed_word=dut.soc.fetched_instruction;
                if (executed_pc==0) starts=starts+1;
                if (starts==3) begin
                    if (bytes_seen!=36 || !views_checked || dut.soc.cpu_sp !== 32'h10030 ||
                        dut.soc.CPU.mstatus !== 1 || dut.soc.CPU.mcause !== 0 ||
                        dut.soc.CPU.registerFile[18] !== 0)
                        $fatal(1,"Error en texto, pila o CSR tras dos vueltas");
                    if (STEP_CYCLES==1) begin
                        if (minimum_cycles!=4 || maximum_cycles!=7)
                            $fatal(1,"Cadencia natural inesperada: %0d..%0d",minimum_cycles,maximum_cycles);
                        $display("PASS: reloj normal 25 MHz, sin pausa; 36 bytes, pila/CSR, instrucciones de %0d..%0d ciclos.",minimum_cycles,maximum_cycles);
                    end else
                        $display("PASS: uart_full_demo + putchar, 36 bytes, dos vueltas, pila/CSR y cadencia %0d ciclos.",STEP_CYCLES);
                    $finish;
                end
            end
            if (dut.soc.cs_io && dut.soc.mem_addr[4:0]==8 && dut.soc.mem_wmask[0]) begin
                $display("CHAR %0d %02x INSTRUCTION %0d",bytes_seen,dut.soc.mem_wdata[7:0],executions);
                bytes_seen=bytes_seen+1;
            end
        end
    end
    // Las vistas 0 y 3/4 corresponden a la instruccion realmente ejecutada.
    always @(negedge dut.cpu_clk) begin
        if (dut.resetn_cpu && executions>0) begin
            if (dut.soc.last_pc !== executed_pc || dut.soc.last_instruction !== executed_word)
                $fatal(1,"La captura de PC/instruccion no corresponde a EXECUTE");
            if (tx !== 1) $fatal(1,"Esta variante no debe transmitir UART");
        end
    end
    initial begin
        repeat(10) @(negedge clk);
        resetn=1;
        if ($test$plusargs("waves")) begin
            $dumpfile("cpu_debug.vcd");
            $dumpvars(0,cpu_debug_tb);
        end
    end
    initial begin #20000000; $fatal(1,"Timeout estudio CPU"); end
endmodule
