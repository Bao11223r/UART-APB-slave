// irq_test.sv : irq = OR(INT_STATUS & INT_EN) for every interrupt source
class irq_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  task check_irq(bit exp, string what);
    repeat (2) @(posedge vif.clk);
    void'(env.sb.check({"irq ", what}, exp, vif.irq));
  endtask

  virtual task run_scenario();
    bit [7:0] b;
    bit       ok;
    env.drv.auto_read = 1'b0;

    $display("===== irq_test: all sources masked");
    check_irq(1'b0, "masked (TX FIFO empty but INT_EN = 0)");

    $display("===== irq_test: TX_EMPTY");
    write_reg(ADDR_INT_EN, 32'h1);
    check_irq(1'b1, "TX_EMPTY");
    write_reg(ADDR_CTRL, 32'h2);                 // hold transmission
    expect_tx(8'hC3);
    write_reg(ADDR_TXDATA, 8'hC3);
    check_irq(1'b0, "TX FIFO not empty");
    write_reg(ADDR_CTRL, 32'h3);
    wait_bits(1);
    check_irq(1'b1, "TX FIFO drained");
    env.wait_done();

    $display("===== irq_test: RX_AVAIL");
    write_reg(ADDR_INT_EN, 32'h2);
    check_irq(1'b0, "RX FIFO empty");
    expect_rx(8'h3C);
    env.drv.send_serial(8'h3C);
    check_irq(1'b1, "RX byte available");
    env.drv.read_rx_byte(b, ok);
    check_irq(1'b0, "RX FIFO read empty");

    $display("===== irq_test: FRAME_ERR");
    write_reg(ADDR_INT_EN, 32'h8);
    env.drv.send_serial(8'h99, 1'b1);
    check_irq(1'b1, "FRAME_ERR");
    write_reg(ADDR_INT_STATUS, 32'h8);
    check_irq(1'b0, "FRAME_ERR cleared");

    $display("===== irq_test: RX_OVERRUN");
    write_reg(ADDR_INT_EN, 32'h4);
    for (int i = 0; i < 17; i++) begin
      if (i < 16) expect_rx(8'(i + 8'h40));
      env.drv.send_serial(8'(i + 8'h40));
    end
    check_irq(1'b1, "RX_OVERRUN");
    for (int i = 0; i < 16; i++) env.drv.read_rx_byte(b, ok);
    write_reg(ADDR_INT_STATUS, 32'h4);
    check_irq(1'b0, "RX_OVERRUN cleared");
    write_reg(ADDR_INT_EN, 32'h0);
  endtask
endclass
