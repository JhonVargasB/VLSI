`timescale 1ns/1ps
module femto_TB;
    parameter integer CLOCK_HZ=27000000;
    parameter integer SIM_US=1000;
    reg clk=0, rst_n=0;
    wire [7:0] ui_in,uo_out,uio_out,uio_oe;
    wire flash_miso,ram_miso;
    assign ui_in={5'b0,1'b1,ram_miso,flash_miso}; // RXD en reposo.
    always #(500000000.0/CLOCK_HZ) clk=~clk;
    // Se instancia el wrapper real de Tiny Tapeout, sin saltarse su reset.
    tt_um_femto chip(.clk(clk),.rst_n(rst_n),.ena(1'b1),
        .ui_in(ui_in),.uo_out(uo_out),.uio_in(8'd0),
        .uio_out(uio_out),.uio_oe(uio_oe));
    SpiMemory #(.READ_ONLY(1),.SIZE(4096)) flash0(
        .SCK(uo_out[5]),.CS_N(uo_out[2]),.MOSI(uo_out[0]),.MISO(flash_miso));
    SpiMemory #(.READ_ONLY(0),.SIZE(65536)) ram0(
        .SCK(uo_out[4]),.CS_N(uo_out[3]),.MOSI(uo_out[1]),.MISO(ram_miso));
    wire [31:0] x0=chip.femto0.CPU.registerFile[0];
    wire [31:0] x1=chip.femto0.CPU.registerFile[1];
    wire [31:0] x2=chip.femto0.CPU.registerFile[2];
    wire [31:0] x3=chip.femto0.CPU.registerFile[3];
    wire [31:0] x4=chip.femto0.CPU.registerFile[4];
    wire [31:0] x5=chip.femto0.CPU.registerFile[5];
    wire [31:0] x6=chip.femto0.CPU.registerFile[6];
    wire [31:0] x7=chip.femto0.CPU.registerFile[7];
    wire [31:0] x8=chip.femto0.CPU.registerFile[8];
    wire [31:0] x9=chip.femto0.CPU.registerFile[9];
    wire [31:0] x10=chip.femto0.CPU.registerFile[10];
    wire [31:0] x11=chip.femto0.CPU.registerFile[11];
    wire [31:0] x12=chip.femto0.CPU.registerFile[12];
    wire [31:0] x13=chip.femto0.CPU.registerFile[13];
    wire [31:0] x14=chip.femto0.CPU.registerFile[14];
    wire [31:0] x15=chip.femto0.CPU.registerFile[15];
    wire [31:0] x16=chip.femto0.CPU.registerFile[16];
    wire [31:0] x17=chip.femto0.CPU.registerFile[17];
    wire [31:0] x18=chip.femto0.CPU.registerFile[18];
    wire [31:0] x19=chip.femto0.CPU.registerFile[19];
    wire [31:0] x20=chip.femto0.CPU.registerFile[20];
    wire [31:0] x21=chip.femto0.CPU.registerFile[21];
    wire [31:0] x22=chip.femto0.CPU.registerFile[22];
    wire [31:0] x23=chip.femto0.CPU.registerFile[23];
    wire [31:0] x24=chip.femto0.CPU.registerFile[24];
    wire [31:0] x25=chip.femto0.CPU.registerFile[25];
    wire [31:0] x26=chip.femto0.CPU.registerFile[26];
    wire [31:0] x27=chip.femto0.CPU.registerFile[27];
    wire [31:0] x28=chip.femto0.CPU.registerFile[28];
    wire [31:0] x29=chip.femto0.CPU.registerFile[29];
    wire [31:0] x30=chip.femto0.CPU.registerFile[30];
    wire [31:0] x31=chip.femto0.CPU.registerFile[31];
    initial begin
        $dumpfile("femto_TB.vcd");
        $dumpvars(0,femto_TB);
        // x0..x31 son conexiones de observación: no inicializan ni fuerzan registros.
        repeat(10) @(posedge clk);
        #1 rst_n=1;
        $display("Chip original: reloj=%0d Hz; tiempo=%0d us; sin BENCH ni cambios RTL.",CLOCK_HZ,SIM_US);
        #(SIM_US*1000);
        $display("FIN: PC=%06x; Flash transacciones=%0d, comandos no READ=%0d; RAM transacciones=%0d.",
            chip.femto0.CPU.PC,flash0.transactions,flash0.bad_commands,ram0.transactions);
        $finish;
    end
    // Monitor externo de TX. Periodo efectivo del divisor original: 208 ciclos.
    // No se usa para afirmar compatibilidad con un receptor nominal a 115200.
    localparam real UART_BIT_NS=208000000000.0/CLOCK_HZ;
    integer bit_index;
    reg [7:0] character;
    initial forever begin
        @(negedge uo_out[7]);
        #(UART_BIT_NS*1.5);
        for(bit_index=0;bit_index<8;bit_index=bit_index+1) begin
            character[bit_index]=uo_out[7];
            #UART_BIT_NS;
        end
        $display("UART TX (cadencia efectiva RTL): %02x '%c', stop=%b",character,character,uo_out[7]);
    end
endmodule
