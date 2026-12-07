// overrun_test.sv : 18 bytes arrive while nobody reads -> 16 kept, 2 lost, overrun flag
class overrun_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  virtual task run_scenario();
    bit [7:0] bytes[$];
    bit [7:0] b;
    bit       ok;
    repeat (18) bytes.push_back($urandom_range(255));
    foreach (bytes[i]) begin
      if (i < 16) expect_rx(bytes[i]);           // only the first 16 fit
      env.drv.send_serial(bytes[i]);
    end
    check_reg(ADDR_STATUS, 32'h4, "RX_FULL", 32'h4);
    check_reg(ADDR_STATUS, 32'd16 << 16, "RX_COUNT = 16", 32'h1F_0000);
    check_reg(ADDR_INT_STATUS, 32'h4, "INT_STATUS.RX_OVERRUN set", 32'h4);
    for (int i = 0; i < 16; i++) env.drv.read_rx_byte(b, ok);
    write_reg(ADDR_INT_STATUS, 32'h4);           // W1C
    check_reg(ADDR_INT_STATUS, 32'h0, "RX_OVERRUN cleared", 32'h4);
  endtask
endclass
