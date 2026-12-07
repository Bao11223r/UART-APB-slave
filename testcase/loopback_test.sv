// loopback_test.sv : CTRL.LOOPBACK = 1, bytes written to TXDATA come back in RXDATA,
//                    and uart_txd must stay high (the monitor would report any frame)
class loopback_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  virtual task run_scenario();
    bit [7:0]  bytes[$];
    bit [7:0]  b;
    bit        ok;
    write_reg(ADDR_CTRL, 32'h7);                 // TX_EN | RX_EN | LOOPBACK
    repeat (12) bytes.push_back($urandom_range(255));
    foreach (bytes[i]) begin
      expect_rx(bytes[i]);
      write_reg(ADDR_TXDATA, bytes[i]);
    end
    foreach (bytes[i]) env.drv.read_rx_byte(b, ok);   // the monitor compares each read
    check_reg(ADDR_STATUS, 32'h8, "RX FIFO empty after reading", 32'h8);
    write_reg(ADDR_CTRL, 32'h3);
  endtask
endclass
