// RAM síncrona de un puerto y escritura habilitada por byte.
// El reset del sistema NO borra esta memoria, para permitir inferencia de M9K.
module DataRAM #(
    parameter ADDR_WIDTH = 10
)(
    input wire clk,
    input wire enable,
    input wire [ADDR_WIDTH-1:0] word_addr,
    input wire [31:0] wdata,
    input wire [3:0] wmask,
    output wire [31:0] rdata
);
    localparam WORDS = 1 << ADDR_WIDTH;
    // Patrón de RAM de un puerto de Quartus Standard: dirección registrada
    // y salida continua. Cuatro bancos de 8 bits permiten habilitar cada byte
    // sin convertir la memoria completa en flip-flops.
    reg [ADDR_WIDTH-1:0] read_addr;
    always @(posedge clk)
        if (enable)
            read_addr <= word_addr;

    genvar lane;
    generate
        for (lane = 0; lane < 4; lane = lane + 1) begin: byte_lane
            (* ramstyle = "M9K" *) reg [7:0] memory [0:WORDS-1];
            always @(posedge clk)
                if (enable && wmask[lane])
                    memory[word_addr] <= wdata[lane*8 +: 8];
            assign rdata[lane*8 +: 8] = memory[read_addr];
        end
    endgenerate
endmodule
