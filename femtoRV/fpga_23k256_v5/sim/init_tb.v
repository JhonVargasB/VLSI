`timescale 1ns/1ps
module init_tb;
 parameter FAULT=0,DIV=1;
 reg clk=0,resetn=0;always #22.222 clk=~clk;
 wire cs,sck,mosi,miso,done,failed;wire [7:0] error_code,state;
 SRAM23K256Init #(.HALF_DIV(DIV)) dut(.clk(clk),.resetn(resetn),.miso(miso),.cs_n(cs),.sck(sck),.mosi(mosi),.done(done),.failed(failed),.error_code(error_code),.debug_state(state));
 sram23k256_model #(.FAULT(FAULT)) ram(.cs_n(cs),.sck(sck),.mosi(mosi),.miso(miso));
 initial begin
  #1;ram.memory[0]=8'ha5;ram.memory[32767]=8'h5a;
  repeat(5)@(negedge clk);resetn=1;
  wait(done || failed);
  if(ram.read_frames || ram.write_frames || ram.memory[0]!==8'ha5 || ram.memory[32767]!==8'h5a)$fatal(1,"Init touched array");
  if(ram.mode_writes!=1 || ram.status_reads!=1)$fatal(1,"Expected exactly WRSR and RDSR");
  if(FAULT==0 && (!done || failed || ram.mode!==8'h40))$fatal(1,"Mode setup failed");
  if(FAULT!=0 && (!failed || done || error_code!=1))$fatal(1,"Missing mode error");
  $display("PASS: init only, zero data reads/writes, DIV=%0d FAULT=%0d",DIV,FAULT);$finish;
 end
 initial begin #1000000;$fatal(1,"Timeout");end
endmodule
