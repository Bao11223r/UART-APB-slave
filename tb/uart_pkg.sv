// uart_pkg.sv : register addresses + all testbench classes
package uart_pkg;
  localparam bit [7:0] ADDR_TXDATA     = 8'h00;
  localparam bit [7:0] ADDR_RXDATA     = 8'h04;
  localparam bit [7:0] ADDR_STATUS     = 8'h08;
  localparam bit [7:0] ADDR_CTRL       = 8'h0C;
  localparam bit [7:0] ADDR_BAUD_DIV   = 8'h10;
  localparam bit [7:0] ADDR_INT_EN     = 8'h14;
  localparam bit [7:0] ADDR_INT_STATUS = 8'h18;

  `include "packet.sv"
  `include "stimulus.sv"
  `include "driver.sv"
  `include "monitor.sv"
  `include "scoreboard.sv"
  `include "environment.sv"
endpackage
