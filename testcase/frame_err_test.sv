// frame_err_test.sv : frames with a bad stop bit are dropped and flagged
class frame_err_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  virtual task run_scenario();
    env.stim.send_rx(8'h11);
    env.stim.send_rx(8'h22, 1'b1);               // bad stop bit
    env.stim.send_rx(8'h33);
    env.wait_done();
    check_reg(ADDR_INT_STATUS, 32'h8, "INT_STATUS.FRAME_ERR set", 32'h8);
    check_reg(ADDR_STATUS, 32'h8, "bad byte not in RX FIFO (RX_EMPTY)", 32'h8);
    write_reg(ADDR_INT_STATUS, 32'h8);           // W1C
    check_reg(ADDR_INT_STATUS, 32'h0, "FRAME_ERR cleared", 32'h8);
    env.stim.gen_rx(20, 1'b1);                   // random mix with ~10 % bad frames
  endtask
endclass
