`timescale 1ns/1ps
module cpu_tb;
 parameter START=12,FINISH=524;
 reg clk_driver=0,resetn=0;
 wire clk=clk_driver;
 always #22.222222 clk_driver=~clk_driver;
 wire [31:0] address,wdata;
 wire [3:0] mask;
 wire rstrb;
 reg [31:0] rdata;
 reg [7:0] code[0:4095];
 reg [31:0] data[0:63];
 reg [63:0] cycle_count=0,start_cycle=0,elapsed=0;
 integer i,stores=0;
 FemtoRV32 cpu(.clk(clk),.reset(resetn),.interrupt_request(1'b0),
 .mem_addr(address),.mem_wdata(wdata),.mem_wmask(mask),.mem_rstrb(rstrb),
 .mem_rdata(rdata),.mem_rbusy(1'b0),.mem_wbusy(1'b0));
 always @*begin
  if(address<4096)rdata={code[{address[11:2],2'b00}+3],code[{address[11:2],2'b00}+2],code[{address[11:2],2'b00}+1],code[{address[11:2],2'b00}]};
  else rdata=data[address[7:2]];
 end
 always @(posedge clk)begin
  cycle_count<=cycle_count+1;
  if(resetn && cpu.state==cpu.EXECUTE)begin
   if(cpu.PC==START)start_cycle=cycle_count;
   if(cpu.PC==FINISH)elapsed=cycle_count-start_cycle;
  end
  if(resetn && address[31:16]==16'h0002 && |mask)begin
   if(mask!==4'b1111)$fatal(1,"Unexpected partial store");
   data[address[7:2]]=wdata;stores=stores+1;
   if(address[7:0]==252)begin
    if(wdata!==32'h600d)$fatal(1,"Branch/return failure");
    if(data[0]!==22 || data[1]!==12 || data[2]!==34 || data[3]!==20 || data[4]!==5 || data[5]!==17 || data[6]!==34 || data[7]!==23 || data[8]!==23 || data[9]!==77 || data[10]!==0)
     $fatal(1,"Operand/dependency/x0/load/rd test failed");
    $display("PERF_OPERANDS: cycles=%0d instructions=128 clock_hz=22500000",elapsed);
    $display("PASS: distinct rs1/rs2, equal operands, rd alias, next-instruction dependencies, x0 after ADDI/LUI/ADD/LW, loads, branches, CALL/RET");
    $finish;
   end
  end
 end
 initial begin
  if($test$plusargs("waves"))begin $dumpfile("operands.vcd");$dumpvars(0,cpu_tb);end
  for(i=0;i<64;i=i+1)data[i]=0;
  $readmemh("operand_bench.hex",code);
  repeat(5)@(negedge clk);resetn=1;
 end
 initial begin #1000000;$fatal(1,"CPU timeout pc=%h",cpu.PC);end
endmodule
