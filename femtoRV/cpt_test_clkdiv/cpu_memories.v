// Bloque 2: nucleo CPU original con ROM y RAM internas, sin perifericos.
module CptCpuMemories #(
    parameter PROGRAM_FILE="program_words.hex"
)(
    input wire clk,resetn,
    input wire [3:0] debug_select,
    output reg [15:0] debug_value,
    output reg instruction_toggle
);
    wire [31:0] mem_addr,mem_wdata,mem_rdata;
    wire [3:0] mem_wmask,state;
    wire mem_rstrb;
    wire [31:0] pc,a0,sp,ra,t0,t1,t2;
    wire cs_rom=mem_addr[31:12]==20'h00000;
    wire cs_ram=mem_addr[31:12]==20'h00010;
    wire cs_io=mem_addr[31:16]==16'h0040;
    wire read_request=mem_rstrb && (cs_rom || cs_ram);
    wire write_request=(|mem_wmask) && cs_ram;
    reg read_pending,write_pending;
    wire rbusy=resetn && (read_request || read_pending);
    wire wbusy=resetn && (write_request || write_pending);
    wire [9:0] word_address=mem_addr[11:2];
    (* ramstyle="M9K" *) reg [31:0] rom[0:1023];
    reg [31:0] rom_data;
    wire [31:0] ram_data;
    reg [9:0] ram_read_address;
    reg [31:0] instruction_word,last_pc;
    reg [7:0] last_character;
    integer i;
    initial begin
        for(i=0;i<1024;i=i+1) rom[i]=32'h00000013;
        if(PROGRAM_FILE!="") $readmemh(PROGRAM_FILE,rom);
    end
    assign mem_rdata=cs_rom?rom_data:cs_ram?ram_data:32'd0;
    FemtoRV32 CPU (
        .clk(clk),.reset(resetn),.interrupt_request(1'b0),
        .mem_addr(mem_addr),.mem_wdata(mem_wdata),.mem_wmask(mem_wmask),
        .mem_rdata(mem_rdata),.mem_rstrb(mem_rstrb),.mem_rbusy(rbusy),.mem_wbusy(wbusy),
        .debug_pc(pc),.debug_state(state),.debug_a0(a0),.debug_sp(sp),
        .debug_ra(ra),.debug_t0(t0),.debug_t1(t1),.debug_t2(t2)
    );
    always @(posedge clk) begin
        if (!resetn) begin
            read_pending<=0;write_pending<=0;
            instruction_word<=0;last_pc<=0;last_character<=0;instruction_toggle<=0;
        end else begin
            if (read_pending) read_pending<=0;
            else read_pending<=read_request;
            if (write_pending) write_pending<=0;
            else write_pending<=write_request;
            if (read_request && !read_pending) begin
                if(cs_rom) rom_data<=rom[word_address];
                if(cs_ram) ram_read_address<=word_address;
            end
            if (state==4'b0010 && !rbusy) instruction_word<=mem_rdata;
            if (state==4'b0100) begin
                last_pc<=pc;
                instruction_toggle<=~instruction_toggle;
            end
            // Sin UART: status devuelve 0/listo; DATA solo sirve para observar.
            if (cs_io && mem_addr[4:0]==8 && mem_wmask[0])
                last_character<=mem_wdata[7:0];
        end
    end
    genvar lane;
    generate for(lane=0;lane<4;lane=lane+1) begin: ram_bytes
        (* ramstyle="M9K" *) reg [7:0] memory[0:1023];
        always @(posedge clk)
            if(resetn && write_request && !write_pending && mem_wmask[lane])
                memory[word_address]<=mem_wdata[lane*8+:8];
        assign ram_data[lane*8+:8]=memory[ram_read_address];
    end endgenerate

    // Captura a mitad del ciclo lento, cuando la logica del CPU ya se estabilizo.
    // El display recibe un dato registrado; no necesita un registro en el top.
    always @(negedge clk or negedge resetn) begin
        if (!resetn) debug_value<=0;
        else case(debug_select)
            0: debug_value<=pc[15:0];
            1: debug_value<=last_pc[15:0];
            2: debug_value<=mem_addr[15:0];
            3: debug_value<=instruction_word[15:0];
            4: debug_value<=instruction_word[31:16];
            5: debug_value<=mem_rdata[15:0];
            6: debug_value<=mem_wdata[15:0];
            7: debug_value<={8'd0,last_character};
            8: debug_value<=a0[15:0];
            9: debug_value<=a0[31:16];
            10: debug_value<=sp[15:0];
            11: debug_value<=ra[15:0];
            12: debug_value<=t0[15:0];
            13: debug_value<=t1[15:0];
            14: debug_value<=t2[15:0];
            15: debug_value<={3'd0,cs_io,cs_ram,cs_rom,mem_rstrb,rbusy,wbusy,3'd0,state};
        endcase
    end
endmodule
