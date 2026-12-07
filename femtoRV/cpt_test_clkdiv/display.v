// RZ301: segmentos y selección de dígitos activos en 0.
// segment_n[7:0] = {dp,g,f,e,d,c,b,a}. digit_n[0] es DIG1 (derecha).
// Se apagan los cuatro dígitos antes de cambiar segmentos para evitar sombras.
module CptDisplay #(
    parameter integer SCAN_CYCLES = 12500 // 1 kHz por cuadro con clk=50 MHz
)(
    input wire clk,
    input wire resetn,
    input wire [15:0] value,
    input wire [3:0] switch_n,
    output wire [3:0] debug_select,
    output reg [7:0] segment_n,
    output reg [3:0] digit_n
);
    reg [3:0] switch_meta,switch_sync;
    assign debug_select=switch_sync;
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin switch_meta<=0;switch_sync<=0;end
        else begin switch_meta<=~switch_n;switch_sync<=switch_meta;end
    end
    localparam integer WIDTH = (SCAN_CYCLES < 2) ? 1 : $clog2(SCAN_CYCLES);
    reg [WIDTH-1:0] counter;
    reg [1:0] digit;
    reg [15:0] frame;

    function [7:0] encode;
        input [3:0] nibble;
        begin
            case (nibble)
                0: encode=8'hc0; 1: encode=8'hf9;
                2: encode=8'ha4; 3: encode=8'hb0;
                4: encode=8'h99; 5: encode=8'h92;
                6: encode=8'h82; 7: encode=8'hf8;
                8: encode=8'h80; 9: encode=8'h90;
                10: encode=8'h88; 11: encode=8'h83;
                12: encode=8'hc6; 13: encode=8'ha1;
                14: encode=8'h86; 15: encode=8'h8e;
                default: encode=8'hff;
            endcase
        end
    endfunction

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            counter <= 0;
            digit <= 0;
            frame <= 0;
            segment_n <= 8'hff;
            digit_n <= 4'hf;
        end else begin
            if (counter == SCAN_CYCLES - 1) begin
                counter <= 0;
                digit <= digit + 1'b1;
                digit_n <= 4'hf;
            end else begin
                counter <= counter + 1'b1;
            end
            if (counter == 0) begin
                // Captura de cuadro: los cuatro dígitos muestran la misma muestra.
                if (digit == 0) begin
                    frame <= value;
                    segment_n <= encode(value[3:0]);
                end else begin
                    case (digit)
                        1: segment_n <= encode(frame[7:4]);
                        2: segment_n <= encode(frame[11:8]);
                        3: segment_n <= encode(frame[15:12]);
                    endcase
                end
                digit_n <= 4'hf;
            end else if (counter == 1) begin
                digit_n <= ~(4'b0001 << digit);
            end
        end
    end
endmodule
