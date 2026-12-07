// test_pkg.sv : all test classes
package test_pkg;
  import uart_pkg::*;

  `include "base_test.sv"
  `include "reg_test.sv"
  `include "tx_test.sv"
  `include "rx_test.sv"
  `include "loopback_test.sv"
  `include "baud_test.sv"
  `include "frame_err_test.sv"
  `include "overrun_test.sv"
  `include "irq_test.sv"
  `include "random_test.sv"
  `include "baud_tol_test.sv"
  `include "corner_test.sv"
endpackage
