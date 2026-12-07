// SoC sintetizable para FPGA. Es una alternativa a OpenLane/src/femto.v.
// Seleccionar UNO de los dos módulos femto al compilar.
module femto #(
    parameter PROGRAM_FILE = "program_words.hex"
)(
    input wire clk,
    input wire resetn,
    input wire uart_rx,
    output wire uart_tx,
    input wire [3:0] debug_select,
    output reg [15:0] debug_value,
    output wire debug_busy,
    output wire debug_uart_selected
);
    wire [31:0] mem_addr, mem_wdata, mem_rdata;
    wire [3:0] mem_wmask;
    wire mem_rstrb, mem_rbusy, mem_wbusy;
    wire [31:0] prog_data, ram_data, uart_data;
    wire prog_busy, ram_rbusy, ram_wbusy, uart_led;
    wire [31:0] cpu_pc;
    wire [3:0] cpu_state;
    wire [31:0] cpu_a0, cpu_sp, cpu_ra, cpu_t0, cpu_t1, cpu_t2;
    wire cs_prog = mem_addr[31:16] == 16'h0000;
    wire cs_ram = mem_addr[31:16] == 16'h0001;
    wire cs_uart = mem_addr[31:16] == 16'h0040;

    assign mem_rdata = cs_prog ? prog_data : cs_ram ? ram_data : cs_uart ? uart_data : 32'd0;
    assign mem_rbusy = prog_busy | ram_rbusy;
    assign mem_wbusy = ram_wbusy;
    assign debug_busy = mem_rbusy | mem_wbusy;
    assign debug_uart_selected = cs_uart;

    FemtoRV32 CPU (
        .clk(clk), .reset(resetn), .interrupt_request(1'b0),
        .mem_addr(mem_addr), .mem_rdata(mem_rdata), .mem_rstrb(mem_rstrb),
        .mem_wdata(mem_wdata), .mem_wmask(mem_wmask),
        .mem_rbusy(mem_rbusy), .mem_wbusy(mem_wbusy),
        .debug_pc(cpu_pc), .debug_state(cpu_state),
        .debug_a0(cpu_a0), .debug_sp(cpu_sp), .debug_ra(cpu_ra),
        .debug_t0(cpu_t0), .debug_t1(cpu_t1), .debug_t2(cpu_t2)
    );
    MappedProgramMemory #(.INIT_FILE(PROGRAM_FILE)) program_mem (
        .clk(clk), .resetn(resetn), .cs(cs_prog), .mem_addr(mem_addr),
        .mem_rstrb(mem_rstrb), .mem_rdata(prog_data), .mem_rbusy(prog_busy)
    );
    MappedDataMemory data_mem (
        .clk(clk), .resetn(resetn), .cs(cs_ram), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wmask(mem_wmask), .mem_rstrb(mem_rstrb),
        .mem_rdata(ram_data), .mem_rbusy(ram_rbusy), .mem_wbusy(ram_wbusy)
    );
    // La referencia del generador UART es 25 MHz; al dividir más el reloj,
    // se ralentiza también la trama UART. No hay cruces de dominio en el bus.
    peripheral_uart #(.clk_freq(25000000), .baud(115200), .FRACTIONAL_BAUD(1)) uart_mem (
        .clk(clk), .rst(!resetn), .d_in(mem_wdata[7:0]), .cs(cs_uart),
        .addr(mem_addr[4:0]), .wr(mem_wmask[0]), .d_out(uart_data),
        .uart_tx(uart_tx), .uart_rx(uart_rx), .ledout(uart_led)
    );

    // Cuatro dígitos hexadecimales. Los valores de 32 bits tienen vistas alta/baja.
    always @(*) begin
        case (debug_select)
            4'h0: debug_value = cpu_pc[15:0];
            4'h1: debug_value = {8'd0, cpu_pc[23:16]};
            4'h2: debug_value = mem_addr[15:0];
            4'h3: debug_value = mem_addr[31:16];
            4'h4: debug_value = mem_rdata[15:0];
            4'h5: debug_value = mem_rdata[31:16];
            4'h6: debug_value = mem_wdata[15:0];
            4'h7: debug_value = mem_wdata[31:16];
            4'h8: debug_value = cpu_a0[15:0];
            4'h9: debug_value = cpu_a0[31:16];
            4'ha: debug_value = cpu_sp[15:0];
            4'hb: debug_value = cpu_ra[15:0];
            4'hc: debug_value = cpu_t0[15:0];
            4'hd: debug_value = cpu_t1[15:0];
            4'he: debug_value = cpu_t2[15:0];
            4'hf: debug_value = {2'b0, cs_uart, cs_ram, cs_prog,
                                mem_wmask, mem_rstrb, mem_rbusy, mem_wbusy, cpu_state};
        endcase
    end
endmodule
