// Shared SPI mode-0 controller: Flash READ with 24 address bits and 23K256
// READ/WRITE with 16 address bits. SRAM must already be in sequential mode.
// Byte masks use atomic read/modify/write; no WREN is sent to the SRAM.
module UnifiedSPI23K256 #(parameter CLK_DIV=2)(
 input clk,input resetn,input cs_flash,input cs_ram,
 input [31:0] mem_addr,input [31:0] mem_wdata,input [3:0] mem_wmask,
 input mem_rstrb,output reg [31:0] mem_rdata,output mem_busy,
 output reg spi_cs_flash_n,output reg spi_cs_ram_n,output reg spi_sck,
 output spi_mosi,input spi_miso);
 localparam IDLE=0,CMD_ADDR=1,TRANSFER=2,DESELECT=3;
 reg [1:0] state;
 reg [3:0] clk_cnt;
 reg [5:0] bit_cnt,header_last;
 reg [31:0] shift_out,shift_in,wdata_reg;
 reg [15:0] ram_address;
 reg [3:0] write_mask;
 reg is_write,rmw_pending;
 integer lane;
 wire rd=mem_rstrb && (cs_flash || cs_ram);
 wire wr=(|mem_wmask) && cs_ram;
 wire tick=clk_cnt==CLK_DIV-1;
 wire [15:0] next_ram_address={1'b0,mem_addr[14:2],2'b00};
 assign spi_mosi=shift_out[31];
 assign mem_busy=(state!=IDLE) || rd || wr;
 always @(posedge clk or negedge resetn)begin
  if(!resetn)begin
   state<=IDLE;clk_cnt<=0;bit_cnt<=0;header_last<=0;
   shift_out<=0;shift_in<=0;wdata_reg<=0;ram_address<=0;
   write_mask<=0;is_write<=0;rmw_pending<=0;mem_rdata<=0;
   spi_cs_flash_n<=1;spi_cs_ram_n<=1;spi_sck<=0;
  end else begin
   if(state==CMD_ADDR || state==TRANSFER)clk_cnt<=tick ? 0:clk_cnt+1'b1;
   else clk_cnt<=0;
   case(state)
    IDLE:begin
     spi_sck<=0;spi_cs_flash_n<=1;spi_cs_ram_n<=1;bit_cnt<=0;
     if(wr)begin
      ram_address<=next_ram_address;write_mask<=mem_wmask;
      wdata_reg<={mem_wdata[7:0],mem_wdata[15:8],mem_wdata[23:16],mem_wdata[31:24]};
      spi_cs_ram_n<=0;header_last<=23;shift_in<=0;
      // Full SW writes directly; SB/SH first read the old aligned word.
      is_write<=mem_wmask==4'b1111;rmw_pending<=mem_wmask!=4'b1111;
      shift_out<={mem_wmask==4'b1111 ? 8'h02:8'h03,next_ram_address,8'b0};
      state<=CMD_ADDR;
     end else if(rd)begin
      is_write<=0;rmw_pending<=0;shift_in<=0;
      spi_cs_ram_n<=~cs_ram;spi_cs_flash_n<=~cs_flash;
      header_last<=cs_ram ? 23:31;
      shift_out<=cs_ram ? {8'h03,next_ram_address,8'b0}:{8'h03,mem_addr[23:2],2'b00};
      state<=CMD_ADDR;
     end
    end
    CMD_ADDR:if(tick)begin
     spi_sck<=~spi_sck;
     if(spi_sck)begin
      if(bit_cnt==header_last)begin
       bit_cnt<=0;state<=TRANSFER;shift_out<=is_write ? wdata_reg:0;
      end else begin bit_cnt<=bit_cnt+1'b1;shift_out<={shift_out[30:0],1'b0};end
     end
    end
    TRANSFER:if(tick)begin
     spi_sck<=~spi_sck;
     if(!spi_sck)begin
      if(!is_write)shift_in<={shift_in[30:0],spi_miso};
     end else if(bit_cnt==31)begin
      bit_cnt<=0;state<=DESELECT;
      if(!is_write)begin
       mem_rdata<={shift_in[7:0],shift_in[15:8],shift_in[23:16],shift_in[31:24]};
       if(rmw_pending)for(lane=0;lane<4;lane=lane+1)
        if(!write_mask[lane])wdata_reg[31-8*lane-:8]<=shift_in[31-8*lane-:8];
      end
     end else begin
      bit_cnt<=bit_cnt+1'b1;
      if(is_write)shift_out<={shift_out[30:0],1'b0};
     end
    end
    DESELECT:begin
     spi_sck<=0;spi_cs_flash_n<=1;spi_cs_ram_n<=1;
     bit_cnt<=bit_cnt+1'b1;
     if(bit_cnt>=3)begin
      bit_cnt<=0;
      if(rmw_pending)begin
       rmw_pending<=0;is_write<=1;header_last<=23;
       shift_out<={8'h02,ram_address,8'b0};spi_cs_ram_n<=0;state<=CMD_ADDR;
      end else state<=IDLE;
     end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
