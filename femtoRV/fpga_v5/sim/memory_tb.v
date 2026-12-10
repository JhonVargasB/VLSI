`timescale 1ns/1ps
module memory_tb;
 parameter V5=0;
 localparam WORDS=V5 ? 16:32;
 reg clk_driver=0,resetn=0;
 wire clk=clk_driver;
 reg [31:0] address=0,wdata=0;
 reg [3:0] mask=0;
 reg rd=0;
 wire [31:0] stack_data,var_data;
 integer i;
 always #10 clk_driver=~clk_driver;
 SmallDataMemories #(.V5(V5)) dut(.clk(clk),.resetn(resetn),.address(address),
 .wdata(wdata),.wmask(mask),.rstrb(rd),.stack_data(stack_data),.variable_data(var_data));
 task write_word(input [31:0] a,d);
 begin
  @(negedge clk);address=a;wdata=d;mask=15;rd=0;
  @(negedge clk);mask=0;
 end endtask
 task read_word(input [31:0] a,expected,input select_var);
 begin
  @(negedge clk);address=a;rd=1;
  @(negedge clk);rd=0;
  if((select_var ? var_data:stack_data)!==expected)$fatal(1,"Memory at %h got %h expected %h",a,select_var ? var_data:stack_data,expected);
 end endtask
 initial begin
  repeat(3)@(negedge clk);resetn=1;
  for(i=0;i<WORDS;i=i+1)begin
   write_word(32'h10000+4*i,32'ha5000000+i);
   write_word(32'h410000+4*i,32'h5a000000+i);
  end
  for(i=0;i<WORDS;i=i+1)begin
   read_word(32'h10000+4*i,32'ha5000000+i,0);
   read_word(32'h410000+4*i,32'h5a000000+i,1);
  end
  // The reference decodes high16 and uses only the word-index low bits.
  read_word(32'h10000+4*WORDS,32'ha5000000,0);
  read_word(32'h410000+4*WORDS,32'h5a000000,1);
  @(negedge clk);resetn=0;
  write_word(32'h10000,32'hdeadbeef);
  @(negedge clk);resetn=1;
  read_word(32'h10000,32'ha5000000,0);
  read_word(32'h410000,32'h5a000000,1);
  $display("PASS: %0dx32 stack/variables independent, every word, first/last, reference alias at size boundary, reset disables writes",WORDS);
  $finish;
 end
 initial begin #100000;$fatal(1,"Memory timeout");end
endmodule
