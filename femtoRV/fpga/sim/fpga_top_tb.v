`timescale 1ns/1ps
module fpga_top_tb;
    parameter integer HALF_DIV=1;
    reg clk=0;
    always #10 clk=~clk;
    reg resetn=0;
    reg [3:0] switches=4'hf;
    wire tx;
    wire [7:0] segments;
    wire [3:0] digits, leds;
    fpga_top #(.CPU_HALF_DIV(HALF_DIV), .DISPLAY_SCAN_CYCLES(5)) dut (
        .clk_50(clk), .reset_n(resetn), .switch_n(switches),
        .uart_rx(1'b1), .uart_tx(tx), .segment_n(segments), .digit_n(digits), .led_n(leds)
    );
    initial begin
        repeat(10) @(negedge clk);
        resetn=1;
    end
    localparam integer BIT_NS=8681 * HALF_DIV; // Receptor independiente: 115200 / HALF_DIV.
    reg [7:0] value;
    integer bit_index, count=0, selector;
    reg [31:0] halt_pc;
    reg [15:0] expected;
    initial begin
        if (!$value$plusargs("halt_pc=%h", halt_pc))
            $fatal(1,"Falta direccion halt del ELF");
        if ($test$plusargs("waves")) begin
            $dumpfile("fpga_top.vcd");
            $dumpvars(0,fpga_top_tb);
        end
        repeat(30) begin
            @(negedge tx);
            #(BIT_NS/2);
            if (tx !== 0) $fatal(1,"Start UART incorrecto");
            for (bit_index=0; bit_index<8; bit_index=bit_index+1) begin
                #BIT_NS; value[bit_index]=tx;
            end
            #BIT_NS;
            if (tx !== 1) $fatal(1,"Stop UART incorrecto");
            $display("UART_BYTE %0d %02x",count,value);
            count=count+1;
        end
        repeat(4000*HALF_DIV) @(negedge clk);
        if (dut.soc.cpu_pc !== halt_pc || dut.soc.cpu_sp !== 32'h11000 || tx !== 1)
            $fatal(1,"No termina correctamente: PC=%h sp=%h TX=%b",dut.soc.cpu_pc,dut.soc.cpu_sp,tx);
        for (selector=0; selector<16; selector=selector+1) begin
            switches=~selector;
            repeat(8) @(negedge clk);
            case(selector)
                0: expected=dut.soc.cpu_pc[15:0];
                1: expected={8'd0,dut.soc.cpu_pc[23:16]};
                2: expected=dut.soc.mem_addr[15:0];
                3: expected=dut.soc.mem_addr[31:16];
                4: expected=dut.soc.mem_rdata[15:0];
                5: expected=dut.soc.mem_rdata[31:16];
                6: expected=dut.soc.mem_wdata[15:0];
                7: expected=dut.soc.mem_wdata[31:16];
                8: expected=dut.soc.cpu_a0[15:0];
                9: expected=dut.soc.cpu_a0[31:16];
                10: expected=dut.soc.cpu_sp[15:0];
                11: expected=dut.soc.cpu_ra[15:0];
                12: expected=dut.soc.cpu_t0[15:0];
                13: expected=dut.soc.cpu_t1[15:0];
                14: expected=dut.soc.cpu_t2[15:0];
                15: expected={2'b0,dut.soc.cs_uart,dut.soc.cs_ram,dut.soc.cs_prog,
                              dut.soc.mem_wmask,dut.soc.mem_rstrb,dut.soc.mem_rbusy,
                              dut.soc.mem_wbusy,dut.soc.cpu_state};
            endcase
            if (dut.debug_value !== expected)
                $fatal(1,"Seleccion %h: esperado %h, obtenido %h",selector,expected,dut.debug_value);
        end
        // Reinicio en operación, incluyendo divisor y dominio lento.
        #3 resetn=0;
        #1;
        if (digits !== 4'hf || dut.cpu_clk !== 0 || dut.resetn_cpu !== 0)
            $fatal(1,"Reset global no llega a todos los dominios");
        $display("PASS: fpga_top DIV=%0d, UART, pila, halt, 16 selecciones y reset.",HALF_DIV);
        $finish;
    end
    initial begin #(10000000*HALF_DIV); $fatal(1,"Timeout FPGA"); end
endmodule
