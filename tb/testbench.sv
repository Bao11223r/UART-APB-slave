// testbench.sv : static part of the testbench (clock, reset, interface, DUT)
//   The test is chosen at run time, compile once and run many times:
//     vsim ... +tx_test            (course Makefile style: make run TESTNAME=tx_test)
//     vsim ... +TESTNAME=tx_test
`timescale 1ns/1ps
module testbench;
  import uart_pkg::*;
  import test_pkg::*;

  logic clk;

  uart_if vif (clk);

  apb_uart_top dut (
    .clk      (clk),
    .rst_n    (vif.rst_n),
    .psel     (vif.psel),
    .penable  (vif.penable),
    .pwrite   (vif.pwrite),
    .paddr    (vif.paddr),
    .pwdata   (vif.pwdata),
    .prdata   (vif.prdata),
    .pready   (vif.pready),
    .pslverr  (vif.pslverr),
    .uart_rxd (vif.uart_rxd),
    .uart_txd (vif.uart_txd),
    .irq      (vif.irq)
  );

  // 50 MHz clock
  initial begin
    clk = 1'b0;
    forever #10 clk = ~clk;
  end

  // one handle per test class; "test" points to the selected one (polymorphism)
  base_test      test;
  reg_test       t_reg;
  tx_test        t_tx;
  rx_test        t_rx;
  loopback_test  t_loopback;
  baud_test      t_baud;
  frame_err_test t_frame_err;
  overrun_test   t_overrun;
  irq_test       t_irq;
  random_test    t_random;
  baud_tol_test  t_baud_tol;
  corner_test    t_corner;

  string names[$] = {"reg_test", "tx_test", "rx_test", "loopback_test", "baud_test",
                     "frame_err_test", "overrun_test", "irq_test", "random_test", "baud_tol_test",
                     "corner_test"};

  initial begin
    string testname;

    if (!$value$plusargs("TESTNAME=%s", testname)) begin
      testname = "tx_test";
      foreach (names[i]) if ($test$plusargs(names[i])) testname = names[i];
    end
    $display("========== Running %s ==========", testname);

    case (testname)
      "reg_test":       begin t_reg       = new(vif); test = t_reg;       end
      "tx_test":        begin t_tx        = new(vif); test = t_tx;        end
      "rx_test":        begin t_rx        = new(vif); test = t_rx;        end
      "loopback_test":  begin t_loopback  = new(vif); test = t_loopback;  end
      "baud_test":      begin t_baud      = new(vif); test = t_baud;      end
      "frame_err_test": begin t_frame_err = new(vif); test = t_frame_err; end
      "overrun_test":   begin t_overrun   = new(vif); test = t_overrun;   end
      "irq_test":       begin t_irq       = new(vif); test = t_irq;       end
      "random_test":    begin t_random    = new(vif); test = t_random;    end
      "baud_tol_test":  begin t_baud_tol  = new(vif); test = t_baud_tol;  end
      "corner_test":    begin t_corner    = new(vif); test = t_corner;    end
      default: $fatal(1, "Unknown test %s", testname);
    endcase

    vif.rst_n = 1'b0;
    test.env.drv.init();
    #100 vif.rst_n = 1'b1;

    test.run();
    $display("End simulation");
    $finish;
  end

  // timeout guard
  initial begin
    #100ms;
    $display("ERROR: simulation timeout");
    $finish;
  end
endmodule
