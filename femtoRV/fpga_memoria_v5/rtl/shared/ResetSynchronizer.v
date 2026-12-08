// Aserción asíncrona, liberación después de tres flancos del dominio destino.
module ResetSynchronizer (
    input wire clk,
    input wire external_resetn,
    output wire resetn
);
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [2:0] synchronizer;
    always @(posedge clk or negedge external_resetn) begin
        if (!external_resetn)
            synchronizer <= 3'b000;
        else
            synchronizer <= {synchronizer[1:0], 1'b1};
    end
    assign resetn = synchronizer[2];
endmodule
