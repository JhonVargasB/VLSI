`timescale 1ns/1ps
module internal_memories_tb;
    reg clk = 0;
    always #5 clk = ~clk;
    reg resetn = 0;
    reg program_cs = 1, program_rd = 0;
    reg [31:0] program_addr = 0;
    wire [31:0] program_data;
    wire program_busy;
    reg ram_cs = 1, ram_rd = 0;
    reg [31:0] ram_addr = 32'h00010000, ram_wdata = 0;
    reg [3:0] ram_wmask = 0;
    wire [31:0] ram_data;
    wire ram_rbusy, ram_wbusy;
    integer mask, lane;
    reg [31:0] expected;

    // Ocho palabras para verificar todos los extremos y accesos fuera de rango.
    MappedProgramMemory #(.ADDR_WIDTH(3), .INIT_FILE("program_test.hex")) prog (
        .clk(clk), .resetn(resetn), .cs(program_cs),
        .mem_addr(program_addr), .mem_rstrb(program_rd),
        .mem_rdata(program_data), .mem_rbusy(program_busy)
    );
    MappedDataMemory #(.ADDR_WIDTH(3)) ram (
        .clk(clk), .resetn(resetn), .cs(ram_cs), .mem_addr(ram_addr),
        .mem_wdata(ram_wdata), .mem_wmask(ram_wmask), .mem_rstrb(ram_rd),
        .mem_rdata(ram_data), .mem_rbusy(ram_rbusy), .mem_wbusy(ram_wbusy)
    );

    task read_program(input [31:0] addr, input [31:0] value);
        begin
            @(negedge clk); program_addr = addr; program_rd = 1;
            #1;
            if (program_busy !== 1) $fatal(1, "ROM: busy no sube con la solicitud");
            @(negedge clk); program_rd = 0;
            while (program_busy) @(negedge clk);
            if (program_data !== value)
                $fatal(1, "ROM[%h]: esperado %h, obtenido %h", addr, value, program_data);
        end
    endtask

    task write_ram(input [31:0] addr, input [31:0] value, input [3:0] bytes);
        begin
            @(negedge clk); ram_addr = addr; ram_wdata = value; ram_wmask = bytes;
            #1;
            if (ram_wbusy !== (bytes != 0)) $fatal(1, "RAM: busy de escritura incorrecto");
            @(negedge clk); ram_wmask = 0;
            while (ram_wbusy) @(negedge clk);
        end
    endtask

    task read_ram(input [31:0] addr, input [31:0] value);
        begin
            @(negedge clk); ram_addr = addr; ram_rd = 1;
            #1;
            if (ram_rbusy !== 1) $fatal(1, "RAM: busy no sube con la lectura");
            @(negedge clk); ram_rd = 0;
            while (ram_rbusy) @(negedge clk);
            if (ram_data !== value)
                $fatal(1, "RAM[%h]: esperado %h, obtenido %h", addr, value, ram_data);
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        if (program_busy !== 0 || ram_rbusy !== 0 || ram_wbusy !== 0)
            $fatal(1, "Busy activo durante reset");
        resetn = 1;
        read_program(0, 32'h11223344);
        read_program(4, 32'hAABBCCDD);
        read_program(31, 32'h55667788); // Se alinea a palabra; byte lo elige CPU.
        // cs=0 y dirección inválida: no alias, no acceso, dato cero.
        @(negedge clk); program_cs = 0; program_rd = 1;
        #1;
        if (program_busy !== 0 || program_data !== 0) $fatal(1, "ROM no seleccionada");
        @(negedge clk); program_cs = 1; program_addr = 32;
        #1;
        if (program_busy !== 0 || program_data !== 0) $fatal(1, "ROM fuera de rango");
        @(negedge clk); program_rd = 0;
        read_program(0, 32'h11223344);

        write_ram(32'h10000, 32'hA1B2C3D4, 4'b1111);
        write_ram(32'h1001C, 32'h87654321, 4'b1111);
        read_ram(32'h10000, 32'hA1B2C3D4);
        read_ram(32'h1001C, 32'h87654321);
        for (mask = 0; mask < 16; mask = mask + 1) begin
            write_ram(32'h10000, 32'hA1B2C3D4, 4'b1111);
            write_ram(32'h10000, 32'h11223344, mask[3:0]);
            expected = 32'hA1B2C3D4;
            for (lane = 0; lane < 4; lane = lane + 1)
                if (mask[lane]) expected[lane*8 +: 8] = (32'h11223344 >> (lane*8));
            read_ram(32'h10000, expected);
        end
        // Intentos de escritura no seleccionada y fuera de rango no alteran RAM.
        @(negedge clk); ram_cs = 0; ram_wmask = 15; ram_wdata = 0;
        #1;
        if (ram_wbusy !== 0 || ram_data !== 0) $fatal(1, "RAM no seleccionada");
        @(negedge clk); ram_cs = 1; ram_addr = 32'h10020;
        #1;
        if (ram_wbusy !== 0 || ram_data !== 0) $fatal(1, "RAM fuera de rango");
        @(negedge clk); ram_addr = 32'hFFFF; // Por debajo de BASE_ADDR.
        #1;
        if (ram_wbusy !== 0 || ram_data !== 0) $fatal(1, "RAM debajo de BASE_ADDR");
        @(negedge clk); ram_wmask = 0;
        read_ram(32'h10000, 32'h11223344);
        read_ram(32'h1001C, 32'h87654321);
        // Reset durante una lectura: cancela busy pero conserva el contenido.
        @(negedge clk); ram_addr = 32'h10000; ram_rd = 1;
        @(negedge clk); resetn = 0; ram_rd = 0; ram_wmask = 15; ram_wdata = 0;
        repeat (2) @(negedge clk);
        if (ram_rbusy !== 0 || ram_wbusy !== 0) $fatal(1, "Reset no cancela busy");
        ram_wmask = 0; resetn = 1;
        read_ram(32'h10000, 32'h11223344);
        read_program(0, 32'h11223344);
        $display("PASS: ROM, RAM, 16 mascaras, limites, chip select y reset.");
        $finish;
    end
    initial begin
        #20000;
        $fatal(1, "Timeout en prueba de memorias");
    end
endmodule
