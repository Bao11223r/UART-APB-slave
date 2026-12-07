// -----------------------------------------------------------------------------
// uart_rx : 8N1 receiver with 16x oversampling
//   - rxd is synchronised with two flip-flops
//   - a frame starts on a falling edge; the start bit is re-checked in its
//     middle (8 ticks later) so a short glitch is ignored
//   - data and stop bits are sampled in the middle (every 16 ticks)
//   - valid pulses for one clock at the end of the stop bit sample;
//     frame_err = 1 when the stop bit was 0
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module uart_rx (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       tick,       // 16 x baud
  input  logic       rxd,
  output logic       valid,
  output logic [7:0] data,
  output logic       frame_err,
  output logic       busy
);
  typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
  state_t     state;
  logic [3:0] tcnt;
  logic [2:0] bidx;
  logic       rx_meta, rx_sync, rx_prev;

  assign busy = (state != IDLE);

  // two-flop synchroniser + previous value for edge detection
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      rx_meta <= 1'b1;
      rx_sync <= 1'b1;
      rx_prev <= 1'b1;
    end else begin
      rx_meta <= rxd;
      rx_sync <= rx_meta;
      rx_prev <= rx_sync;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state     <= IDLE;
      tcnt      <= '0;
      bidx      <= '0;
      data      <= '0;
      valid     <= 1'b0;
      frame_err <= 1'b0;
    end else begin
      valid <= 1'b0;
      case (state)
        IDLE: begin
          if (rx_prev && !rx_sync) begin   // falling edge = possible start bit
            tcnt  <= '0;
            state <= START;
          end
        end
        START: if (tick) begin
`ifdef BUG_RX_EARLY_SAMPLE
          if (tcnt == 4'd3) begin          // injected bug: samples at 1/4 of each bit
`else
          if (tcnt == 4'd7) begin          // middle of the start bit
`endif
            tcnt <= '0;
            bidx <= '0;
`ifdef BUG_RX_NO_GLITCH_FILTER
            state <= DATA;                  // injected bug: start bit not re-checked
`else
            state <= rx_sync ? IDLE : DATA; // high again -> it was a glitch
`endif
          end else tcnt <= tcnt + 4'd1;
        end
        DATA: if (tick) begin
          if (tcnt == 4'd15) begin         // middle of a data bit
            tcnt <= '0;
            data <= {rx_sync, data[7:1]};  // LSB first
            if (bidx == 3'd7) state <= STOP;
            else              bidx  <= bidx + 3'd1;
          end else tcnt <= tcnt + 4'd1;
        end
        STOP: if (tick) begin
          if (tcnt == 4'd15) begin         // middle of the stop bit
            tcnt      <= '0;
            valid     <= 1'b1;
`ifdef BUG_NO_FRAME_ERR
            frame_err <= 1'b0;             // injected bug: stop bit never checked
`else
            frame_err <= !rx_sync;
`endif
            state     <= IDLE;
          end else tcnt <= tcnt + 4'd1;
        end
        default: state <= IDLE;
      endcase
    end
  end
endmodule
