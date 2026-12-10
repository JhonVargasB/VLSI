// Interfaz de CPU para DataRAM: lectura, escritura y máscara de cuatro bytes.
// Pulsos de solicitud de un ciclo; la CPU debe esperar mientras busy=1.
module MappedDataMemory #(
    parameter ADDR_WIDTH = 10,
    parameter [31:0] BASE_ADDR = 32'h00010000
)(
    input wire clk,
    input wire resetn,
    input wire cs,
    input wire [31:0] mem_addr,
    input wire [31:0] mem_wdata,
    input wire [3:0] mem_wmask,
    input wire mem_rstrb,
    output wire [31:0] mem_rdata,
    output wire mem_rbusy,
    output wire mem_wbusy
);
    localparam [31:0] SIZE_BYTES = (1 << ADDR_WIDTH) * 4;
    wire [31:0] offset = mem_addr - BASE_ADDR;
    wire in_range = (mem_addr >= BASE_ADDR) && (offset < SIZE_BYTES);
    wire write_request = cs && in_range && (|mem_wmask);
    // Si se solicitan ambas operaciones, la escritura tiene prioridad.
    wire read_request = cs && in_range && mem_rstrb && !write_request;
    wire request = write_request || read_request;
    reg pending;
    reg pending_write;
    wire access_enable = resetn && !pending && request;
    wire [31:0] data;

    assign mem_rbusy = resetn && ((pending && !pending_write) || read_request);
    assign mem_wbusy = resetn && ((pending && pending_write) || write_request);
    assign mem_rdata = (resetn && cs && in_range) ? data : 32'd0;

    always @(posedge clk) begin
        if (!resetn) begin
            pending <= 1'b0;
            pending_write <= 1'b0;
        end else if (pending) begin
            pending <= 1'b0;
        end else begin
            pending <= request;
            if (request)
                pending_write <= write_request;
        end
    end
    DataRAM #(.ADDR_WIDTH(ADDR_WIDTH)) storage (
        .clk(clk), .enable(access_enable),
        .word_addr(offset[ADDR_WIDTH+1:2]), .wdata(mem_wdata),
        .wmask(write_request ? mem_wmask : 4'b0000), .rdata(data)
    );
endmodule
