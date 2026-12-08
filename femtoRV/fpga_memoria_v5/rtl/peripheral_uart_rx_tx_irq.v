module peripheral_uart_rx_tx_irq#(
	parameter          clk_freq = 25000000,
	parameter          baud     = 115200
)(
    input clk,
    input rst,
    input [7:0]d_in,
    input cs,
    input [4:0]addr,
    input wr,
    output reg [31:0] d_out,
    output uart_tx,
    output wire irq,
    input  uart_rx,
    output reg ledout=0
);

//------------------------------------ regs and wires-------------------------------
reg [1:0] s; 	     //selector mux_4  and demux_4
reg [7:0] d_in_uart = 0; // data in uart
reg [7:0] uart_ctrl = 0; // data in uart
wire [7:0] rx_data;  // data received
wire tx_busy;        // uart transmitting
wire rx_error;       // reception error
wire rx_avail;       // data received
//------------------------------------ regs and wires-------------------------------

// One clk pulse after TX completes. Do not interrupt while TX is busy.
reg tx_busy_previous;
always @(posedge clk) begin
    if (rst) tx_busy_previous <= 1'b0;
    else tx_busy_previous <= tx_busy;
end
// RX availability is sticky in the UART motor until CTRL[0] acknowledges it.
// Emit one pulse on its rising edge instead of holding the CPU request high.
reg rx_avail_previous;
always @(posedge clk) begin
    if (rst) rx_avail_previous <= 1'b0;
    else rx_avail_previous <= rx_avail;
end
wire irq_tx = tx_busy_previous && !tx_busy;
wire irq_rx = rx_avail && !rx_avail_previous;
assign irq = !rst && (irq_tx || irq_rx);
// A slow instruction fetch may leave CTRL.tx_wr high for a whole frame.
// Convert the rising control request into one start pulse, avoiding repeats.
reg tx_request_previous;
always @(posedge clk) begin
    if (rst) tx_request_previous <= 1'b0;
    else tx_request_previous <= uart_ctrl[3];
end
wire tx_start = !rst && uart_ctrl[3] && !tx_request_previous;

//----address_decoder (one selection bit for register) ------------------
always @(*) begin
	case (addr)
		5'h08:begin s = (cs) ? 2'b01 : 2'b00 ;end //{24'b0, rx_data}
		5'h10:begin s = (cs) ? 2'b10 : 2'b00 ;end //{22'b0, tx_busy, rx_avail, rx_error, 7'b0}
		default: s = 2'b00;
	endcase
end

//Input Registers
always @(posedge clk) begin
  if(rst) begin
    ledout <= 0;
    d_in_uart <= 0;
	uart_ctrl <= 0;
  end
  else begin
	d_in_uart <= (s[0] & wr) ? d_in[7:0] : d_in_uart; // data in uart
	uart_ctrl <= (s[1] & wr) ? d_in[7:0] : uart_ctrl; // data controller 5'b0, LED, tx_wr, rx_ack
	ledout    <= uart_ctrl[2];	// write ledout register
  end
end

//Output registers
always @(*) begin
	case (s)
		2'b01: d_out= {24'b0, rx_data};
		2'b10: d_out= {22'b0, tx_busy, rx_avail, rx_error, 7'b0};
		default: d_out = 32'b00;
	endcase
end

uart #(
	.freq_hz(  clk_freq ),
	.baud(     baud     ),
    .FRACTIONAL_BAUD(1)
)uart0(
	.reset(    rst          ),
	.clk(      clk          ),
	.uart_rxd( uart_rx      ),
	.uart_txd( uart_tx      ),
	.rx_data(  rx_data      ),
	.rx_avail( rx_avail     ),
	.rx_error( rx_error     ),
	.rx_ack(   uart_ctrl[0] ),
	.tx_data(  d_in_uart    ),
	.tx_wr(    tx_start     ),
	.tx_busy(  tx_busy)
);
endmodule
