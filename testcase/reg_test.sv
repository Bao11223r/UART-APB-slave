// reg_test.sv : reset values, read/write registers, read-only registers, PSLVERR
class reg_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  virtual task configure();               // keep reset values for the first checks
  endtask

  virtual task run_scenario();
    bit [31:0] data;
    $display("===== reg_test: reset values");
    check_reg(ADDR_CTRL,       32'h3,  "CTRL reset");
    check_reg(ADDR_BAUD_DIV,   32'd26, "BAUD_DIV reset");
    check_reg(ADDR_INT_EN,     32'h0,  "INT_EN reset");
    check_reg(ADDR_INT_STATUS, 32'h1,  "INT_STATUS reset (TX_EMPTY)");
    check_reg(ADDR_STATUS,     32'hA,  "STATUS reset (TX_EMPTY | RX_EMPTY)");

    $display("===== reg_test: read/write registers");
    write_reg(ADDR_BAUD_DIV, 32'hFFFF_ABCD);
    check_reg(ADDR_BAUD_DIV, 32'h0000_ABCD, "BAUD_DIV keeps 16 bits");
    write_reg(ADDR_BAUD_DIV, 32'd26);
    write_reg(ADDR_INT_EN, 32'hFFFF_FFFF);
    check_reg(ADDR_INT_EN, 32'hF, "INT_EN keeps 4 bits");
    write_reg(ADDR_INT_EN, 32'h0);
    write_reg(ADDR_CTRL, 32'h4);
    check_reg(ADDR_CTRL, 32'h4, "CTRL = LOOPBACK only");
    write_reg(ADDR_CTRL, 32'h3);

    $display("===== reg_test: read-only registers ignore writes");
    write_reg(ADDR_STATUS, 32'hFFFF_FFFF);
    check_reg(ADDR_STATUS, 32'hA, "STATUS unchanged");
    write_reg(ADDR_RXDATA, 32'h5A);
    check_reg(ADDR_STATUS, 32'hA, "RXDATA write does not fill RX FIFO");

    $display("===== reg_test: error responses");
    read_reg(ADDR_RXDATA, data, 1'b1);           // RX FIFO empty
    write_reg(8'h1C, 32'h0, 1'b1);               // unmapped
    read_reg (8'h1C, data, 1'b1);
    read_reg (8'hFC, data, 1'b1);
    write_reg(8'h02, 32'h0, 1'b1);               // unaligned
    read_reg (ADDR_TXDATA, data);                // write-only: reads as 0, no error
    void'(env.sb.check("TXDATA reads as 0", 32'h0, data));

    $display("===== reg_test: TX FIFO full -> PSLVERR");
    write_reg(ADDR_CTRL, 32'h2);                 // TX_EN = 0, bytes stay in the FIFO
    for (int i = 0; i < 16; i++) begin
      expect_tx(8'(i));                          // expected later on uart_txd
      write_reg(ADDR_TXDATA, i);
    end
    check_reg(ADDR_STATUS, 32'h1, "STATUS TX_FULL", 32'h1);
    check_reg(ADDR_STATUS, 32'd16 << 8, "STATUS TX_COUNT = 16", 32'h1F00);
    write_reg(ADDR_TXDATA, 32'hEE, 1'b1);        // 17th byte refused
    write_reg(ADDR_CTRL, 32'h3);                 // send the 16 bytes
  endtask
endclass
