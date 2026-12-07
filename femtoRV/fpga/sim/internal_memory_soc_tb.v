`timescale 1ns/1ps
// Integración DE SIMULACIÓN: no sustituye al top SPI ni asigna pines de FPGA.
module internal_memory_soc_tb;
    reg clk = 0;
    always #20 clk = ~clk; // Igual que el testbench SPI de referencia: 25 MHz.
    reg resetn = 0;
    wire [31:0] mem_addr, mem_wdata, mem_rdata;
    wire [3:0] mem_wmask;
    wire mem_rstrb, prog_busy, ram_rbusy, ram_wbusy;
    wire [31:0] prog_data, ram_data, uart_data;
    wire uart_tx, led;
    wire [31:0] a0 = CPU.registerFile[10];
    wire [31:0] ra = CPU.registerFile[1];
    wire [31:0] sp = CPU.registerFile[2];
    wire cs_prog = mem_addr[31:16] == 16'h0000;
    wire cs_ram = mem_addr[31:16] == 16'h0001;
    wire cs_uart = mem_addr[31:16] == 16'h0040;
    assign mem_rdata = cs_prog ? prog_data : cs_ram ? ram_data : cs_uart ? uart_data : 32'd0;

    FemtoRV32 CPU (
        .clk(clk), .reset(resetn), .interrupt_request(1'b0),
        .mem_addr(mem_addr), .mem_rdata(mem_rdata), .mem_rstrb(mem_rstrb),
        .mem_wdata(mem_wdata), .mem_wmask(mem_wmask),
        .mem_rbusy(prog_busy | ram_rbusy), .mem_wbusy(ram_wbusy)
    );
    MappedProgramMemory #(.INIT_FILE("program_words.hex")) program_mem (
        .clk(clk), .resetn(resetn), .cs(cs_prog), .mem_addr(mem_addr),
        .mem_rstrb(mem_rstrb), .mem_rdata(prog_data), .mem_rbusy(prog_busy)
    );
    MappedDataMemory data_mem (
        .clk(clk), .resetn(resetn), .cs(cs_ram), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wmask(mem_wmask), .mem_rstrb(mem_rstrb),
        .mem_rdata(ram_data), .mem_rbusy(ram_rbusy), .mem_wbusy(ram_wbusy)
    );
    // Se conserva deliberadamente la UART original para aislar la memoria.
    peripheral_uart #(.clk_freq(27000000), .baud(115200)) uart_mem (
        .clk(clk), .rst(!resetn), .d_in(mem_wdata[7:0]), .cs(cs_uart),
        .addr(mem_addr[4:0]), .wr(|mem_wmask), .d_out(uart_data),
        .uart_tx(uart_tx), .uart_rx(1'b1), .ledout(led)
    );
    initial begin
        repeat (5) @(negedge clk);
        resetn = 1;
    end
    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("internal_memory.vcd");
            $dumpvars(0, internal_memory_soc_tb);
        end
    end

    integer byte_count = 0, bit_index;
    reg [7:0] value;
    // Periodo efectivo del divisor UART actual; no valida 115200 nominales.
    localparam BIT_NS = 40 * 16 * ((27000000 / 115200 / 16) - 1);
    initial forever begin
        @(negedge uart_tx);
        if (resetn) begin
            #(BIT_NS/2);
            if (uart_tx !== 0) $fatal(1, "UART: inicio incorrecto");
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                #BIT_NS; value[bit_index] = uart_tx;
            end
            #BIT_NS;
            if (uart_tx !== 1) $fatal(1, "UART: parada incorrecta");
            $display("UART_BYTE %0d %02x", byte_count, value);
            byte_count = byte_count + 1;
            if (byte_count == 30) begin
                $display("PASS: 30 bytes UART con programa y pila en memoria interna.");
                $finish;
            end
        end
    end
    initial begin
        #6000000;
        $fatal(1, "Timeout: CPU PC=%h, state=%b", CPU.PC, CPU.state);
    end
endmodule
