`timescale 1ns/1ps
// Esclavo externo ideal SPI modo 0: comando de 8 bits + dirección de 24 bits.
// Modelo de protocolo, no modelo temporal completo de un componente concreto.
// FLASH: READ 03, sin programación. SRAM: READ 03 / WRITE 02, secuencial.
// No tolera 06 como READ ni compensa el desplazamiento del controlador.
module SpiMemory #(
    parameter READ_ONLY=1,
    parameter SIZE=4096
)(
    input wire SCK, CS_N, MOSI,
    output reg MISO=1'b1
);
    reg [7:0] memory[0:SIZE-1];
    reg [31:0] header=0;
    reg [7:0] command=0, write_byte=0;
    reg [23:0] address=0;
    integer bit_count=0, i, index, bit_index;
    integer transactions=0, bad_commands=0;
    reg [1023:0] image;
    initial begin
        for(i=0;i<SIZE;i=i+1) memory[i]=READ_ONLY ? 8'hff : 8'h00;
        if(READ_ONLY) begin
            if(!$value$plusargs("firmware=%s",image)) $fatal(1,"Falta +firmware=...");
            $readmemh(image,memory);
        end
    end
    always @(posedge SCK or posedge CS_N) begin
        if(CS_N) begin
            header=0; command=0; address=0; bit_count=0; write_byte=0;
        end else begin
            // Asentamiento de eventos simultáneos; no añade ciclos de reloj.
            #0.001;
            if(!CS_N) begin
                if(bit_count<32) begin
                    header={header[30:0],MOSI};
                    if(bit_count==31) begin
                        command=header[31:24]; address=header[23:0];
                        transactions=transactions+1;
                        if(command!=8'h03 && !(command==8'h02 && !READ_ONLY))
                            bad_commands=bad_commands+1;
                        if(transactions<=8)
                            $display("SPI %m: comando=%02x direccion=%06x",command,address);
                    end
                end else if(!READ_ONLY && command==8'h02) begin
                    write_byte={write_byte[6:0],MOSI};
                    if((bit_count-32)%8==7)
                        memory[(address+(bit_count-32)/8)%SIZE]=write_byte;
                end
                bit_count=bit_count+1;
            end
        end
    end
    always @(negedge SCK or posedge CS_N) begin
        if(CS_N) MISO<=1'b1;
        else begin
            #0.002;
            if(!CS_N && command==8'h03 && bit_count>=32) begin
                index=(address+(bit_count-32)/8)%SIZE;
                bit_index=7-(bit_count-32)%8;
                MISO<=memory[index][bit_index];
            end else MISO<=1'b1;
        end
    end
endmodule
