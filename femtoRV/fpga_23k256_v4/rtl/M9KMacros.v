// FPGA implementations of the logical OpenRAM interfaces.
// FPGA_M9K is defined only by the Quartus project. Simulation uses the same
// one-cycle contract. There are no asynchronous read/debug ports.
module M9K1RW(input clk,input en,input we,input [4:0] addr,
 input [31:0] din,output [31:0] dout);
`ifdef FPGA_M9K
 altsyncram #(.intended_device_family("Cyclone IV E"),
  .operation_mode("SINGLE_PORT"),.ram_block_type("M9K"),
  .width_a(32),.widthad_a(5),.numwords_a(32),
  .outdata_reg_a("UNREGISTERED"),.power_up_uninitialized("TRUE")) storage(
  .clock0(clk),.clocken0(en),.aclr0(1'b0),
  .address_a(addr),.data_a(din),.wren_a(we),.rden_a(!we),.q_a(dout));
`else
 reg [31:0] words[0:31];reg [31:0] q;
 always @(posedge clk)if(en)begin if(we)words[addr]<=din;else q<=words[addr];end
 assign dout=q;
`endif
endmodule
module M9K1RW1R(input clk,input read_en,input write_en,
 input [4:0] rs1_id,rs2_id,rd_id,input [31:0] din,
 output [31:0] rs1,rs2);
`ifdef FPGA_M9K
 altsyncram #(.intended_device_family("Cyclone IV E"),
  .operation_mode("BIDIR_DUAL_PORT"),.ram_block_type("M9K"),
  .width_a(32),.widthad_a(5),.numwords_a(32),
  .width_b(32),.widthad_b(5),.numwords_b(32),
  .address_reg_b("CLOCK0"),.indata_reg_b("CLOCK0"),
  .wrcontrol_wraddress_reg_b("CLOCK0"),
  .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_mixed_ports("DONT_CARE"),
  .power_up_uninitialized("TRUE")) storage(
  .clock0(clk),.clocken0(1'b1),.aclr0(1'b0),
  .address_a(write_en ? rd_id:rs2_id),.data_a(din),
  .wren_a(write_en),.rden_a(read_en),.q_a(rs2),
  .address_b(rs1_id),.data_b(32'b0),.wren_b(1'b0),.rden_b(read_en),.q_b(rs1));
`else
 reg [31:0] words[0:31];reg [31:0] q0,q1;
 always @(posedge clk)begin
  if(write_en)words[rd_id]<=din;
  else if(read_en)q0<=words[rs2_id];
 end
 always @(posedge clk)if(read_en)q1<=words[rs1_id];
 assign rs1=q1;assign rs2=q0;
`endif
endmodule
