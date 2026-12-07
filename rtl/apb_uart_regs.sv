// -----------------------------------------------------------------------------
// apb_uart_regs : APB3 slave and register bank
//
//   0x00 TXDATA     WO  write pushes a byte into the TX FIFO (PSLVERR if full)
//   0x04 RXDATA     RO  read pops a byte from the RX FIFO   (PSLVERR if empty)
//   0x08 STATUS     RO  [0] TX_FULL  [1] TX_EMPTY [2] RX_FULL [3] RX_EMPTY
//                       [4] TX_BUSY  [5] RX_BUSY
//                       [12:8] TX_COUNT  [20:16] RX_COUNT
//   0x0C CTRL       RW  [0] TX_EN  [1] RX_EN  [2] LOOPBACK        reset 0x3
//   0x10 BAUD_DIV   RW  [15:0] tick = clk / (BAUD_DIV + 1)        reset 26
//   0x14 INT_EN     RW  [3:0] enable for the INT_STATUS bits      reset 0
//   0x18 INT_STATUS     [0] TX_EMPTY  (RO, level)
//                       [1] RX_AVAIL  (RO, level: RX FIFO not empty)
//                       [2] RX_OVERRUN (W1C, sticky)
//                       [3] FRAME_ERR  (W1C, sticky)
//   other addresses: PSLVERR. Writes to RO registers are ignored.
//   PREADY is always 1 (no wait states).
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module apb_uart_regs (
  input  logic        clk,
  input  logic        rst_n,
  // APB3
  input  logic        psel,
  input  logic        penable,
  input  logic        pwrite,
  input  logic [7:0]  paddr,
  input  logic [31:0] pwdata,
  output logic [31:0] prdata,
  output logic        pready,
  output logic        pslverr,
  // TX FIFO
  output logic        tx_push,
  output logic [7:0]  tx_wdata,
  input  logic        tx_full,
  input  logic        tx_empty,
  input  logic [4:0]  tx_count,
  // RX FIFO
  output logic        rx_pop,
  input  logic [7:0]  rx_rdata,
  input  logic        rx_full,
  input  logic        rx_empty,
  input  logic [4:0]  rx_count,
  // UART status and events
  input  logic        tx_busy,
  input  logic        rx_busy,
  input  logic        evt_overrun,
  input  logic        evt_frame_err,
  // configuration
  output logic        tx_en,
  output logic        rx_en,
  output logic        loopback,
  output logic [15:0] baud_div,
  output logic        irq
);
  localparam logic [7:0] A_TXDATA = 8'h00, A_RXDATA = 8'h04, A_STATUS = 8'h08, A_CTRL = 8'h0C,
                         A_BAUD   = 8'h10, A_INT_EN = 8'h14, A_INT_ST = 8'h18;

  logic       access, wr, rd, addr_ok;
  logic [3:0] int_en, int_status;
  logic       st_overrun, st_frame_err;

  assign access = psel && penable;
  assign wr     = access &&  pwrite;
  assign rd     = access && !pwrite;
  assign pready = 1'b1;

  always_comb begin
    case (paddr)
      A_TXDATA, A_RXDATA, A_STATUS, A_CTRL, A_BAUD, A_INT_EN, A_INT_ST: addr_ok = 1'b1;
      default:                                                          addr_ok = 1'b0;
    endcase
  end

  // error response: unknown address, write into a full TX FIFO, read of an empty RX FIFO
`ifdef BUG_NO_RX_EMPTY_ERR
  assign pslverr = access && (!addr_ok                  // injected bug: empty read not flagged
                              || (wr && (paddr == A_TXDATA) && tx_full));
`else
  assign pslverr = access && (!addr_ok
                              || (wr && (paddr == A_TXDATA) && tx_full)
                              || (rd && (paddr == A_RXDATA) && rx_empty));
`endif

  // FIFO access
  assign tx_push  = wr && (paddr == A_TXDATA) && !tx_full;
  assign tx_wdata = pwdata[7:0];
  assign rx_pop   = rd && (paddr == A_RXDATA) && !rx_empty;

  // configuration registers + sticky status
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      tx_en        <= 1'b1;
      rx_en        <= 1'b1;
      loopback     <= 1'b0;
      baud_div     <= 16'd26;
      int_en       <= 4'h0;
      st_overrun   <= 1'b0;
      st_frame_err <= 1'b0;
    end else begin
      if (wr) begin
        case (paddr)
          A_CTRL:   {loopback, rx_en, tx_en} <= pwdata[2:0];
          A_BAUD:   baud_div <= pwdata[15:0];
          A_INT_EN: int_en   <= pwdata[3:0];
          default: ;
        endcase
      end
      // sticky bits: a new event wins over a clear in the same cycle
      if (evt_overrun)                             st_overrun   <= 1'b1;
      else if (wr && (paddr == A_INT_ST) && pwdata[2]) st_overrun   <= 1'b0;
      if (evt_frame_err)                           st_frame_err <= 1'b1;
      else if (wr && (paddr == A_INT_ST) && pwdata[3]) st_frame_err <= 1'b0;
    end
  end

  assign int_status = {st_frame_err, st_overrun, !rx_empty, tx_empty};
`ifdef BUG_IRQ_NO_MASK
  assign irq        = |int_status;                      // injected bug: INT_EN ignored
`else
  assign irq        = |(int_status & int_en);
`endif

  // read data
  always_comb begin
    prdata = 32'h0;
    if (rd) begin
      case (paddr)
        A_RXDATA: prdata = {24'h0, rx_empty ? 8'h00 : rx_rdata};
        A_STATUS: prdata = {11'h0, rx_count, 3'h0, tx_count,
                            2'b00, rx_busy, tx_busy, rx_empty, rx_full, tx_empty, tx_full};
        A_CTRL:   prdata = {29'h0, loopback, rx_en, tx_en};
        A_BAUD:   prdata = {16'h0, baud_div};
        A_INT_EN: prdata = {28'h0, int_en};
        A_INT_ST: prdata = {28'h0, int_status};
        default:  prdata = 32'h0;
      endcase
    end
  end
endmodule
