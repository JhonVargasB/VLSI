`timescale 1ns/1ps
// Prueba aislada del controlador ORIGINAL. El chip completo usa femto_TB.v.
module flash_script_tb;
    parameter integer WORDS=1;
    reg clk=0,reset=0,rstrb=0;
    reg [19:0] word_address=0;
    wire [31:0] rdata;
    wire rbusy,SCK,CS_N,MOSI,MISO;
    always #10 clk=~clk;
    MappedSPIFlash dut(.clk(clk),.reset(reset),.rstrb(rstrb),.word_address(word_address),
        .rdata(rdata),.rbusy(rbusy),.CLK(SCK),.CS_N(CS_N),.MOSI(MOSI),.MISO(MISO));
    SpiMemory memory_model(.SCK(SCK),.CS_N(CS_N),.MOSI(MOSI),.MISO(MISO));
    reg [31:0] expected[0:1023];
    reg [7:0] command;
    reg [23:0] address;
    integer phase,word_index,cycles,encoded,correct,wrong,bad,total_correct=0,total_wrong=0;
    always @(negedge CS_N) begin command=0;address=0;end
    always @(posedge SCK) begin
        #0.004;
        if(!CS_N && memory_model.bit_count==32) begin
            command=memory_model.command;address=memory_model.address;
        end
    end
    initial begin
        if(!$value$plusargs("encoded=%d",encoded)) $fatal(1,"Falta encoded");
        $readmemh("expected_words.hex",expected);
        for(phase=0;phase<3;phase=phase+1) begin
            correct=0;wrong=0;bad=0;
            for(word_index=0;word_index<WORDS;word_index=word_index+1) begin
                reset=0;rstrb=0;word_address=word_index;
                repeat(5) @(posedge clk);
                #1 reset=1;
                repeat(3+phase) @(posedge clk);
                #1 rstrb=1;
                @(posedge clk);#1 rstrb=0;
                cycles=0;
                while(rbusy && cycles<500) begin @(posedge clk);#1;cycles=cycles+1;end
                if(cycles>=500) $fatal(1,"Timeout de lectura");
                if(command!=8'h03 || address!=4*word_index) bad=bad+1;
                else if(rdata===expected[word_index]) correct=correct+1;
                else wrong=wrong+1;
            end
            $display("RESULTADO shift=%0d fase=%0d correctas=%0d datos_incorrectos=%0d comando_direccion_incorrectos=%0d",encoded,phase,correct,wrong,bad);
            total_correct=total_correct+correct;total_wrong=total_wrong+wrong;
        end
        if(encoded && (total_wrong!=0 || total_correct==0)) $fatal(1,"La compensación de datos no coincide");
        if(!encoded && total_wrong==0) $fatal(1,"La prueba no detectó el desfase original");
        $display("OK: comparación de datos terminada; no certifica el arranque del sistema ni corrige comandos.");
        $finish;
    end
endmodule
