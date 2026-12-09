module FirmwareImage #(parameter BLOCKS=16,parameter INIT_FILE="firmware_blocks.hex")(
 input wire clk,input wire [7:0] block_index,output wire [127:0] data);
 (* ramstyle="M9K" *) reg [127:0] image[0:BLOCKS-1];
 reg [7:0] address;
 initial $readmemh(INIT_FILE,image);
 always @(posedge clk)address<=block_index;
 assign data=image[address];
endmodule
