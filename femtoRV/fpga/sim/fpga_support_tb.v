`timescale 1ns/1ps
module fpga_support_tb;
    reg clk=0;
    always #10 clk=~clk;
    reg resetn=0;
    wire fast, slow;
    reg [15:0] value=16'h0123;
    wire [7:0] segments;
    wire [3:0] digits;
    reg txd=1;
    wire activity_led_n;
    reg activity_test_done=0;
    UartActivityLED #(.HOLD_CYCLES(8)) activity(clk,resetn,txd,activity_led_n);
    ClockDivider #(.HALF_DIV(1)) d1(clk, resetn, fast);
    ClockDivider #(.HALF_DIV(3)) d3(clk, resetn, slow);
    SevenSegmentDisplay #(.SCAN_CYCLES(5)) display(clk, resetn, value, segments, digits);
    reg [7:0] codes [0:15];
    reg [7:0] previous_segments;
    reg [3:0] previous_digits;
    integer group, cycle, nibble;
    time edge_time;
    always @(negedge clk) begin
        if (resetn) begin
            if (digits !== 4'hf && digits !== 4'he && digits !== 4'hd &&
                digits !== 4'hb && digits !== 4'h7)
                $fatal(1, "Mas de un digito activo: %h", digits);
            if (segments !== previous_segments && previous_digits !== 4'hf)
                $fatal(1, "Cambio de segmentos sin intervalo apagado");
        end
        previous_segments=segments;
        previous_digits=digits;
    end
    initial begin
        wait(resetn);
        @(negedge clk);
        if (activity_led_n !== 1) $fatal(1,"LED UART encendido en reposo");
        txd=0;
        @(negedge clk);
        if (activity_led_n !== 0) $fatal(1,"LED UART no detecta TX bajo");
        txd=1;
        repeat(7) @(negedge clk);
        if (activity_led_n !== 0) $fatal(1,"Pulso LED UART demasiado corto");
        @(negedge clk);
        if (activity_led_n !== 1) $fatal(1,"LED UART no se apaga tras la espera");
        txd=0;
        @(negedge clk); txd=1;
        repeat(4) @(negedge clk);
        txd=0;
        @(negedge clk); txd=1;
        repeat(7) @(negedge clk);
        if (activity_led_n !== 0) $fatal(1,"LED UART no prolonga un segundo pulso");
        @(negedge clk);
        if (activity_led_n !== 1) $fatal(1,"LED UART queda encendido");
        activity_test_done=1;
    end
    initial begin
        codes[0]=8'hc0; codes[1]=8'hf9; codes[2]=8'ha4; codes[3]=8'hb0;
        codes[4]=8'h99; codes[5]=8'h92; codes[6]=8'h82; codes[7]=8'hf8;
        codes[8]=8'h80; codes[9]=8'h90; codes[10]=8'h88; codes[11]=8'h83;
        codes[12]=8'hc6; codes[13]=8'ha1; codes[14]=8'h86; codes[15]=8'h8e;
        repeat(3) @(negedge clk);
        resetn=1;
        @(posedge fast); edge_time=$time;
        @(posedge fast);
        if ($time-edge_time != 40) $fatal(1, "Divisor 1 incorrecto");
        @(posedge slow); edge_time=$time;
        @(posedge slow);
        if ($time-edge_time != 120) $fatal(1, "Divisor 3 incorrecto");
        for (group=0; group<4; group=group+1) begin
            @(negedge clk);
            case(group)
                0: value=16'h0123; 1: value=16'h4567;
                2: value=16'h89ab; 3: value=16'hcdef;
            endcase
            repeat(45) @(negedge clk);
            for (cycle=0; cycle<20; cycle=cycle+1) begin
                @(negedge clk);
                case(digits)
                    // Orden fisico confirmado en placa: DIG1 derecha, DIG4 izquierda.
                    4'he: nibble=value[3:0]; 4'hd: nibble=value[7:4];
                    4'hb: nibble=value[11:8]; 4'h7: nibble=value[15:12];
                    default: nibble=-1;
                endcase
                if (nibble>=0 && segments !== codes[nibble])
                    $fatal(1, "Display: valor=%h digitos=%h segmentos=%h", value,digits,segments);
            end
        end
        // Pulso de reset independiente del flanco: debe apagar inmediatamente.
        #3 resetn=0;
        #1;
        if (fast !== 0 || slow !== 0 || digits !== 4'hf || segments !== 8'hff || activity_led_n !== 1 || !activity_test_done)
            $fatal(1, "Reset asincrono incorrecto");
        $display("PASS: divisores, 16 simbolos hexadecimales, orden, apagado entre digitos y pulso LED UART.");
        $finish;
    end
    initial begin #100000; $fatal(1,"Timeout support"); end
endmodule
