`timescale 1ns/1ps
module internal_memory_isa_tb;
    internal_memory_soc_tb soc();
    integer received = 0;
    reg [31:0] expected [0:9];
    initial begin
        expected[0]=32'h1122AA44;
        expected[1]=32'hBEEFAA44;
        expected[2]=32'hFFFFFFAA;
        expected[3]=32'h000000AA;
        expected[4]=32'hFFFFBEEF;
        expected[5]=32'h0000BEEF;
        expected[6]=32'hDEADBEEF;
        expected[7]=32'h87654321;
        expected[8]=32'h00000000;
        expected[9]=32'h76543210;
    end
    // Solo comprueba escrituras reales al bus, no valores transitorios de a0.
    always @(negedge soc.clk) begin
        if (soc.resetn && (|soc.mem_wmask) && soc.mem_addr == 32'h00400008) begin
            if (soc.mem_wdata !== expected[received])
                $fatal(1, "Acceso CPU %0d: esperado %h, recibido %h", received, expected[received], soc.mem_wdata);
            received = received + 1;
            if (received == 10) begin
                $display("PASS: CPU SW/LW, SB/LBU/LB, SH/LHU/LH, vecinos, limite de RAM, x0 y constante ROM.");
                $finish;
            end
        end
    end
endmodule
