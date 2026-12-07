// -----------------------------------------------------------------------------
// apb_uart_top : APB3 UART (8N1, 16-byte TX/RX FIFOs, programmable baud)
//
//   APB --> apb_uart_regs --> TX FIFO --> uart_tx --> uart_txd
//                         <-- RX FIFO <-- uart_rx <-- uart_rxd
//   uart_baud_gen drives both sides with a 16 x baud tick.
//   LOOPBACK: TX output is routed to the receiver, uart_txd stays high.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module apb_uart_top (
  input  logic        clk,
  input  logic        rst_n,
  // APB3 slave
  input  logic        psel,
  input  logic        penable,
  input  logic        pwrite,
  input  logic [7:0]  paddr,
  input  logic [31:0] pwdata,
  output logic [31:0] prdata,
  output logic        pready,
  output logic        pslverr,
  // serial line
  input  logic        uart_rxd,
  output logic        uart_txd,
  // interrupt
  output logic        irq
);
  logic        tick;
  logic        tx_en, rx_en, loopback;
  logic [15:0] baud_div;

  logic        tx_push, tx_full, tx_empty, tx_start, tx_busy, txd;
  logic [7:0]  tx_wdata, tx_rdata;
  logic [4:0]  tx_count;

  logic        rx_pop, rx_full, rx_empty, rx_valid, rx_ferr, rx_busy, rx_in;
  logic [7:0]  rx_rdata, rx_data;
  logic [4:0]  rx_count;
  logic        rx_push, evt_overrun, evt_frame_err;

  apb_uart_regs u_regs (
    .clk(clk), .rst_n(rst_n),
    .psel(psel), .penable(penable), .pwrite(pwrite), .paddr(paddr), .pwdata(pwdata),
    .prdata(prdata), .pready(pready), .pslverr(pslverr),
    .tx_push(tx_push), .tx_wdata(tx_wdata), .tx_full(tx_full), .tx_empty(tx_empty), .tx_count(tx_count),
    .rx_pop(rx_pop), .rx_rdata(rx_rdata), .rx_full(rx_full), .rx_empty(rx_empty), .rx_count(rx_count),
    .tx_busy(tx_busy), .rx_busy(rx_busy), .evt_overrun(evt_overrun), .evt_frame_err(evt_frame_err),
    .tx_en(tx_en), .rx_en(rx_en), .loopback(loopback), .baud_div(baud_div), .irq(irq)
  );

  uart_baud_gen u_baud (.clk(clk), .rst_n(rst_n), .baud_div(baud_div), .tick(tick));

  // ---------------- transmit path ----------------
  sync_fifo #(.WIDTH(8), .DEPTH(16)) u_tx_fifo (
    .clk(clk), .rst_n(rst_n),
    .wr_en(tx_push), .wdata(tx_wdata),
    .rd_en(tx_start), .rdata(tx_rdata),
    .full(tx_full), .empty(tx_empty), .count(tx_count)
  );

  assign tx_start = tx_en && !tx_empty && !tx_busy;   // pop and send the next byte

  uart_tx u_tx (
    .clk(clk), .rst_n(rst_n), .tick(tick),
    .start(tx_start), .data(tx_rdata), .busy(tx_busy), .txd(txd)
  );

  assign uart_txd = loopback ? 1'b1 : txd;

  // ---------------- receive path ----------------
  assign rx_in = !rx_en ? 1'b1 : (loopback ? txd : uart_rxd);

  uart_rx u_rx (
    .clk(clk), .rst_n(rst_n), .tick(tick), .rxd(rx_in),
    .valid(rx_valid), .data(rx_data), .frame_err(rx_ferr), .busy(rx_busy)
  );

  // a good byte goes into the RX FIFO; when the FIFO is full it is lost (overrun)
  assign rx_push       = rx_valid && !rx_ferr && !rx_full;
`ifdef BUG_NO_OVERRUN
  assign evt_overrun   = 1'b0;                          // injected bug: lost byte not flagged
`else
  assign evt_overrun   = rx_valid && !rx_ferr &&  rx_full;
`endif
  assign evt_frame_err = rx_valid &&  rx_ferr;

  sync_fifo #(.WIDTH(8), .DEPTH(16)) u_rx_fifo (
    .clk(clk), .rst_n(rst_n),
    .wr_en(rx_push), .wdata(rx_data),
    .rd_en(rx_pop), .rdata(rx_rdata),
    .full(rx_full), .empty(rx_empty), .count(rx_count)
  );
endmodule
