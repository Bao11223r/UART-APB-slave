// -----------------------------------------------------------------------------
// uart_tx : 8N1 transmitter, LSB first, 16 ticks per bit
//   start is accepted only while idle (busy = 0); data is latched on start.
//   txd idles high.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module uart_tx (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       tick,       // 16 x baud
  input  logic       start,
  input  logic [7:0] data,
  output logic       busy,
  output logic       txd
);
  typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
  state_t     state;
  logic [3:0] tcnt;     // tick counter inside one bit (0..15)
  logic [2:0] bidx;     // data bit index (0..7)
  logic [7:0] shreg;

  assign busy = (state != IDLE);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      tcnt  <= '0;
      bidx  <= '0;
      shreg <= '0;
      txd   <= 1'b1;
    end else begin
      case (state)
        IDLE: begin
          txd <= 1'b1;
          if (start) begin
            shreg <= data;
            tcnt  <= '0;
            state <= START;
            txd   <= 1'b0;                  // start bit
          end
        end
        START: if (tick) begin
          if (tcnt == 4'd15) begin
            tcnt  <= '0;
            bidx  <= '0;
            state <= DATA;
`ifdef BUG_TX_MSB_FIRST
            txd   <= shreg[7];                // injected bug: MSB first
`else
            txd   <= shreg[0];
`endif
          end else tcnt <= tcnt + 4'd1;
        end
        DATA: if (tick) begin
          if (tcnt == 4'd15) begin
            tcnt <= '0;
            if (bidx == 3'd7) begin
              state <= STOP;
              txd   <= 1'b1;                // stop bit
            end else begin
              bidx  <= bidx + 3'd1;
`ifdef BUG_TX_MSB_FIRST
              shreg <= shreg << 1;
              txd   <= shreg[6];
`else
              shreg <= shreg >> 1;
              txd   <= shreg[1];
`endif
            end
          end else tcnt <= tcnt + 4'd1;
        end
        STOP: if (tick) begin
          if (tcnt == 4'd15) begin
            tcnt  <= '0;
            state <= IDLE;
          end else tcnt <= tcnt + 4'd1;
        end
        default: state <= IDLE;
      endcase
    end
  end
endmodule
