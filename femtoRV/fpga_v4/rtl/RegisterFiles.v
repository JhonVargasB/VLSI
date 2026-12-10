// OpenRAM-compatible logical register files mapped to explicit M9K modes.
// Cyclone IV uses two physical M9Ks for a 32-bit true-dual-port bank.
module RegisterFile1RW(input clk,input en,input we,input [4:0] addr,
 input [31:0] din,output [31:0] dout);
 wire [31:0] q;
 reg zero_read;
 M9K1RW storage(.clk(clk),.en(en && (!we || addr!=0)),
 .we(we),.addr(addr),.din(din),.dout(q));
 always @(posedge clk)if(en && !we)zero_read<=addr==0;
 assign dout=zero_read ? 32'b0:q;
endmodule
module RegisterFile1RW1R(input clk,input read_en,input write_en,
 input [4:0] rs1_id,rs2_id,rd_id,input [31:0] din,output [31:0] rs1,rs2);
 wire [31:0] q0,q1;
 reg zero0,zero1;
 M9K1RW1R storage(.clk(clk),.read_en(read_en),.write_en(write_en && rd_id!=0),
 .rs1_id(rs1_id),.rs2_id(rs2_id),.rd_id(rd_id),.din(din),.rs1(q1),.rs2(q0));
 always @(posedge clk)if(read_en)begin zero0<=rs2_id==0;zero1<=rs1_id==0;end
 assign rs1=zero1 ? 32'b0:q1;
 assign rs2=zero0 ? 32'b0:q0;
endmodule
