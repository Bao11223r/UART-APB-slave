// -----------------------------------------------------------------------------
// sync_fifo : synchronous FIFO, show-ahead read (rdata = oldest entry)
//   DEPTH must be a power of two.
//   A write when full and a read when empty are ignored.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module sync_fifo #(
  parameter int WIDTH = 8,
  parameter int DEPTH = 16
)(
  input  logic                     clk,
  input  logic                     rst_n,
  input  logic                     wr_en,
  input  logic [WIDTH-1:0]         wdata,
  input  logic                     rd_en,
  output logic [WIDTH-1:0]         rdata,
  output logic                     full,
  output logic                     empty,
  output logic [$clog2(DEPTH):0]   count
);
  localparam int AW = $clog2(DEPTH);

  logic [WIDTH-1:0] mem [DEPTH];
  logic [AW-1:0]    wptr, rptr;
  logic             do_wr, do_rd;

  assign do_wr = wr_en && !full;
  assign do_rd = rd_en && !empty;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wptr  <= '0;
      rptr  <= '0;
      count <= '0;
    end else begin
      if (do_wr) wptr <= wptr + 1'b1;
      if (do_rd) rptr <= rptr + 1'b1;
`ifdef BUG_FIFO_RW_SAME_CYCLE
      if (do_wr)      count <= count + 1'b1;   // injected bug: push+pop in one cycle counts as push
      else if (do_rd) count <= count - 1'b1;
`else
      if (do_wr && !do_rd)      count <= count + 1'b1;
      else if (do_rd && !do_wr) count <= count - 1'b1;
`endif
    end
  end

  always_ff @(posedge clk) begin
    if (do_wr) mem[wptr] <= wdata;
  end

  assign rdata = mem[rptr];
`ifdef BUG_FIFO_FULL_EARLY
  assign full  = (count == DEPTH - 1);      // injected bug: one entry lost
`else
  assign full  = (count == DEPTH);
`endif
  assign empty = (count == 0);
endmodule
