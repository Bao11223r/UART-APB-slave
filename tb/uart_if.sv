// uart_if.sv : interface between the testbench classes and the DUT
`timescale 1ns/1ps
interface uart_if (input logic clk);
  logic        rst_n;
  // APB3
  logic        psel;
  logic        penable;
  logic        pwrite;
  logic [7:0]  paddr;
  logic [31:0] pwdata;
  logic [31:0] prdata;
  logic        pready;
  logic        pslverr;
  // serial line and interrupt
  logic        uart_rxd;    // driven by the testbench
  logic        uart_txd;    // driven by the DUT
  logic        irq;

  // simple APB protocol checks
  property p_access_after_setup;
    @(posedge clk) disable iff (!rst_n) (psel && !penable) |=> (psel && penable);
  endproperty
  a_access_after_setup: assert property (p_access_after_setup)
    else $error("[uart_if] APB: SETUP phase not followed by ACCESS phase");

  a_penable_needs_psel: assert property (@(posedge clk) disable iff (!rst_n) penable |-> psel)
    else $error("[uart_if] APB: PENABLE without PSEL");
endinterface
