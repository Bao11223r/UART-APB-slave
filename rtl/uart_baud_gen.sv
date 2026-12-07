// -----------------------------------------------------------------------------
// uart_baud_gen : one-clock pulse "tick" at 16 x baud rate
//   tick period = (baud_div + 1) clock cycles
//   baud rate   = f_clk / (16 * (baud_div + 1))
//   e.g. 50 MHz, baud_div = 26 -> 115 741 baud (+0.47 % from 115 200)
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module uart_baud_gen (
  input  logic        clk,
  input  logic        rst_n,
  input  logic [15:0] baud_div,
  output logic        tick
);
  logic [15:0] cnt;

  // ">=" instead of "==" so a smaller divisor written on the fly takes effect at once
`ifdef BUG_BAUD_OFF_BY_ONE
  assign tick = (cnt + 16'd1 >= baud_div);  // injected bug: period = BAUD_DIV
`else
  assign tick = (cnt >= baud_div);
`endif

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)    cnt <= '0;
    else if (tick) cnt <= '0;
    else           cnt <= cnt + 16'd1;
  end
endmodule
