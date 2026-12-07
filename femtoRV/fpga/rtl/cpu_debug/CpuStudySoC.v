// Variante de estudio: CPU + ROM/RAM. No instancia UART, SPI ni multiplicador.
module CpuStudySoC #(
    parameter integer STEP_CYCLES=25000000,
    parameter PROGRAM_FILE="program_words.hex"
)(
    input wire clk, resetn,
    input wire [3:0] debug_select,
    output reg [15:0] debug_value,
    output wire step_indicator
);
    wire [31:0] mem_addr,mem_wdata,mem_rdata,prog_data,ram_data;
    wire [3:0] mem_wmask,cpu_state;
    wire mem_rstrb,prog_busy,ram_rbusy,ram_wbusy;
    wire [31:0] cpu_pc,cpu_a0,cpu_sp,cpu_ra,cpu_t0,cpu_t1,cpu_t2;
    wire [31:0] fetched_instruction;
    wire cs_prog=mem_addr[31:16]==16'h0000;
    wire cs_ram=mem_addr[31:16]==16'h0001;
    wire cs_io=mem_addr[31:16]==16'h0040;
    wire mem_rbusy=prog_busy|ram_rbusy;
    wire mem_wbusy=ram_wbusy;
    wire execute=resetn && cpu_state==4'b0100;
    reg [31:0] last_pc,last_instruction,instruction_count;
    reg [7:0] last_character;
    reg step_toggle,last_valid;

    // Sin UART: status=0 (listo). Las escrituras DATA solo se observan.
    assign mem_rdata=cs_prog?prog_data:cs_ram?ram_data:32'd0;
    assign step_indicator=step_toggle;
    FemtoRV32 CPU (
        .clk(clk),.reset(resetn),.interrupt_request(1'b0),
        .mem_addr(mem_addr),.mem_wdata(mem_wdata),.mem_wmask(mem_wmask),
        .mem_rdata(mem_rdata),.mem_rstrb(mem_rstrb),
        .mem_rbusy(mem_rbusy),.mem_wbusy(mem_wbusy),
        .debug_pc(cpu_pc),.debug_state(cpu_state),.debug_a0(cpu_a0),
        .debug_sp(cpu_sp),.debug_ra(cpu_ra),.debug_t0(cpu_t0),
        .debug_t1(cpu_t1),.debug_t2(cpu_t2)
    );
    PacedProgramMemory #(.STEP_CYCLES(STEP_CYCLES),.INIT_FILE(PROGRAM_FILE)) program_mem (
        .clk(clk),.resetn(resetn),.cs(cs_prog),.mem_addr(mem_addr),
        .mem_rstrb(mem_rstrb),.instruction_fetch(cpu_state==4'b0001),
        .mem_rdata(prog_data),.mem_rbusy(prog_busy),
        .fetched_instruction(fetched_instruction)
    );
    MappedDataMemory data_mem (
        .clk(clk),.resetn(resetn),.cs(cs_ram),.mem_addr(mem_addr),
        .mem_wdata(mem_wdata),.mem_wmask(mem_wmask),.mem_rstrb(mem_rstrb),
        .mem_rdata(ram_data),.mem_rbusy(ram_rbusy),.mem_wbusy(ram_wbusy)
    );
    always @(posedge clk) begin
        if (!resetn) begin
            last_pc<=0; last_instruction<=0; instruction_count<=0;
            last_character<=0; step_toggle<=0;
            last_valid<=0;
        end else begin
            if (execute) begin
                last_pc<=cpu_pc;
                last_instruction<=fetched_instruction;
                instruction_count<=instruction_count+1'b1;
                step_toggle<=~step_toggle;
                last_valid<=1;
            end
            if (cs_io && mem_addr[4:0]==5'h08 && mem_wmask[0])
                last_character<=mem_wdata[7:0];
        end
    end
    always @(*) begin
        case(debug_select)
            4'h0: debug_value=last_pc[15:0];
            4'h1: debug_value=cpu_pc[15:0];
            4'h2: debug_value=mem_addr[15:0];
            4'h3: debug_value=last_instruction[15:0];
            4'h4: debug_value=last_instruction[31:16];
            4'h5: debug_value=instruction_count[15:0];
            4'h6: debug_value=mem_wdata[15:0];
            4'h7: debug_value={8'd0,last_character};
            4'h8: debug_value=cpu_a0[15:0];
            4'h9: debug_value=cpu_a0[31:16];
            4'ha: debug_value=cpu_sp[15:0];
            4'hb: debug_value=cpu_ra[15:0];
            4'hc: debug_value=cpu_t0[15:0];
            4'hd: debug_value=cpu_t1[15:0];
            4'he: debug_value=cpu_t2[15:0];
            4'hf: debug_value={3'd0,last_valid,cs_io,cs_ram,cs_prog,
                              mem_rstrb,mem_rbusy,mem_wbusy,2'd0,cpu_state};
        endcase
    end
endmodule
