// Word memories model the reference macro's architectural read latency:
// request at edge N, registered data available for CPU capture at edge N+1.
module WordMemoryM9K(input clk,input en,input we,input [4:0] addr,
 input [31:0] din,output [31:0] dout);
 M9K1RW storage(.clk(clk),.en(en),.we(we),.addr(addr),.din(din),.dout(dout));
endmodule
module WordMemoryCE(input clk,input en,input we,input [3:0] addr,
 input [31:0] din,output reg [31:0] dout);
 wire [511:0] all_words;
 genvar i;
 generate for(i=0;i<16;i=i+1)begin:word_enable
  // One common FPGA clock, independent clock-enable for each 32-bit word.
  (* preserve *) reg [31:0] q;
  always @(posedge clk)if(en && we && addr==i)q<=din;
  assign all_words[32*i+:32]=q;
 end endgenerate
 always @(posedge clk)if(en && !we)dout<=all_words[32*addr+:32];
endmodule
module SmallDataMemories #(parameter V5=0)(input clk,input resetn,
 input [31:0] address,wdata,input [3:0] wmask,input rstrb,
 output [31:0] stack_data,variable_data);
 wire stack_cs=address[31:16]==16'h0001;
 wire variable_cs=address[31:16]==16'h0041;
 wire write_en=|wmask;
 // Reference aliases the upper part of each 64-KiB decoded window.
 // It performs full-word writes for any nonzero mask. Firmware uses SW only.
 generate if(V5)begin:v5_register_words
  WordMemoryCE stack(.clk(clk),.en(resetn && stack_cs && (rstrb || write_en)),
   .we(write_en),.addr(address[5:2]),.din(wdata),.dout(stack_data));
  WordMemoryCE variables(.clk(clk),.en(resetn && variable_cs && (rstrb || write_en)),
   .we(write_en),.addr(address[5:2]),.din(wdata),.dout(variable_data));
 end else begin:v4_sram_macros
  WordMemoryM9K stack(.clk(clk),.en(resetn && stack_cs && (rstrb || write_en)),
   .we(write_en),.addr(address[6:2]),.din(wdata),.dout(stack_data));
  WordMemoryM9K variables(.clk(clk),.en(resetn && variable_cs && (rstrb || write_en)),
   .we(write_en),.addr(address[6:2]),.din(wdata),.dout(variable_data));
 end endgenerate
endmodule
