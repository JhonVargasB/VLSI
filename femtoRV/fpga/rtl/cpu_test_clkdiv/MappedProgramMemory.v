// Interfaz de lectura de CPU para ProgramROM.
// ADDR_WIDTH=10: 1024 palabras = 4096 bytes desde BASE_ADDR.
module MappedProgramMemory #(
    parameter ADDR_WIDTH = 10,
    parameter [31:0] BASE_ADDR = 32'h00000000,
    parameter INIT_FILE = ""
)(
    input wire clk,
    input wire resetn,
    input wire cs,
    input wire [31:0] mem_addr,
    input wire mem_rstrb,
    output wire [31:0] mem_rdata,
    output wire mem_rbusy
);
    localparam [31:0] SIZE_BYTES = (1 << ADDR_WIDTH) * 4;
    wire [31:0] offset = mem_addr - BASE_ADDR;
    wire in_range = (mem_addr >= BASE_ADDR) && (offset < SIZE_BYTES);
    wire request = cs && in_range && mem_rstrb;
    reg pending;
    wire read_enable = resetn && !pending && request;
    wire [31:0] data;

    // Busy inmediato evita que la CPU consuma datos anteriores al aceptar
    // una solicitud. Pending conserva la espera hasta que la salida es válida.
    assign mem_rbusy = resetn && (request || pending);
    assign mem_rdata = (resetn && cs && in_range) ? data : 32'd0;

    always @(posedge clk) begin
        if (!resetn)
            pending <= 1'b0;
        else if (pending)
            pending <= 1'b0;
        else
            pending <= request;
    end
    ProgramROM #(.ADDR_WIDTH(ADDR_WIDTH), .INIT_FILE(INIT_FILE)) storage (
        .clk(clk), .enable(read_enable),
        .word_addr(offset[ADDR_WIDTH+1:2]), .rdata(data)
    );
endmodule
