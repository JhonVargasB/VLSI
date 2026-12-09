`timescale 1ns/1ps
module probe_tb;
 parameter FAULT=0;
 parameter WORDS=8192;
 reg clk=0,resetn=0;
 always #22.222 clk=~clk;
 wire cs_n,sck,mosi,miso,tx,done,failed;
 wire [7:0] error_code,state;
 wire [15:0] failure_address;
 integer lines=0,b;
 reg [7:0] value;
 reg [255:0] line=0;
 localparam real BIT_NS=1000000000.0/115200;
 SRAM23K256Probe #(.HALF_DIV(1),.BOOT_CYCLES(10),.WORDS(WORDS)) dut(
 .clk(clk),.resetn(resetn),.miso(miso),.cs_n(cs_n),.sck(sck),.mosi(mosi),.tx(tx),
 .done(done),.failed(failed),.error_code(error_code),.failure_address(failure_address),.debug_state(state));
 sram23k256_model #(.FAULT(FAULT)) ram(.cs_n(cs_n),.sck(sck),.mosi(mosi),.miso(miso));
 initial forever begin
  @(negedge tx);#(BIT_NS/2);if(tx!==0)$fatal(1,"UART start");
  for(b=0;b<8;b=b+1)begin #(BIT_NS);value[b]=tx;end
  #(BIT_NS);if(tx!==1)$fatal(1,"UART stop");
  if(value==10)begin $display("UART: %0s",line);line=0;lines=lines+1;end
  else line={line[247:0],value};
 end
 initial begin
  repeat(5)@(negedge clk);resetn=1;
  if(FAULT==0)begin
   wait(done);
   if(failed || ram.mode!==8'h40 || ram.write_frames!=2+2*WORDS || ram.read_frames!=2+2*WORDS || lines!=6)
    $fatal(1,"Probe coverage mismatch reads=%0d writes=%0d lines=%0d",ram.read_frames,ram.write_frames,lines);
   $display("PASS: 23K256 configured, 32 KiB patterns A/B, page/end wrap, %0d writes and reads, UART",ram.write_frames);
  end else begin
   wait(failed);wait(dut.state==dut.HALT);
   if(done)$fatal(1,"Fault passed");
   if(FAULT<=3 && error_code!=1)$fatal(1,"Expected mode error, got %h",error_code);
   if((FAULT==4 || FAULT==5) && error_code!=3)$fatal(1,"Expected pattern-A error, got %h",error_code);
   $display("PASS: fault %0d detected, code=%h address=%h",FAULT,error_code,failure_address);
  end
  $finish;
 end
 initial begin #500000000;$fatal(1,"Probe timeout state=%0d",state);end
endmodule
