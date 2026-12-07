// Memoria de programa síncrona; Quartus puede implementarla con bloques M9K.
// INIT_FILE: palabras de 32 bits en hexadecimal, ordenadas por dirección.
module ProgramROM #(
    parameter ADDR_WIDTH = 10,
    parameter INIT_FILE = ""
)(
    input wire clk,
    input wire enable,
    input wire [ADDR_WIDTH-1:0] word_addr,
    output reg [31:0] rdata
);
    localparam WORDS = 1 << ADDR_WIDTH;
    (* ramstyle = "M9K" *) reg [31:0] memory [0:WORDS-1];
    integer index;
    initial begin
        // Sin firmware, el contenido es NOP; no se simula una Flash SPI.
        for (index = 0; index < WORDS; index = index + 1)
            memory[index] = 32'h00000013;
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, memory);
    end
    always @(posedge clk)
        if (enable)
            rdata <= memory[word_addr];
endmodule
