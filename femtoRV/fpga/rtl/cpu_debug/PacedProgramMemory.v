// ROM con espera entre lecturas de INSTRUCCION. Los datos se leen sin pausa.
// El CPU permanece en WAIT_INSTR mediante mem_rbusy, sin modificar su RTL.
module PacedProgramMemory #(
    parameter ADDR_WIDTH=10,
    parameter integer STEP_CYCLES=25000000,
    parameter INIT_FILE=""
)(
    input wire clk, resetn, cs,
    input wire [31:0] mem_addr,
    input wire mem_rstrb, instruction_fetch,
    output wire [31:0] mem_rdata,
    output wire mem_rbusy,
    output reg [31:0] fetched_instruction
);
    localparam integer WIDTH=(STEP_CYCLES<2)?1:$clog2(STEP_CYCLES);
    localparam [31:0] SIZE_BYTES=(1<<ADDR_WIDTH)*4;
    reg [WIDTH-1:0] countdown;
    reg pending, pending_fetch;
    wire valid=cs && mem_addr<SIZE_BYTES;
    wire request=valid && mem_rstrb;
    wire [31:0] word_data;
    assign mem_rbusy=resetn && (request || pending);
    assign mem_rdata=(resetn && valid)?word_data:32'd0;
    ProgramROM #(.ADDR_WIDTH(ADDR_WIDTH),.INIT_FILE(INIT_FILE)) storage (
        .clk(clk),.enable(resetn && request && !pending),
        .word_addr(mem_addr[ADDR_WIDTH+1:2]),.rdata(word_data)
    );
    always @(posedge clk) begin
        if (!resetn) begin
            countdown<=STEP_CYCLES-1;
            pending<=0;
            pending_fetch<=0;
            fetched_instruction<=0;
        end else begin
            if (countdown!=0) countdown<=countdown-1'b1;
            if (pending) begin
                if (!pending_fetch || countdown==0) begin
                    pending<=0;
                    if (pending_fetch) begin
                        countdown<=STEP_CYCLES-1;
                        fetched_instruction<=word_data;
                    end
                end
            end else if (request) begin
                pending<=1;
                pending_fetch<=instruction_fetch;
            end
        end
    end
endmodule
