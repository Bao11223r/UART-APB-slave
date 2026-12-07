// tx_test.sv : CPU -> APB -> TX FIFO -> uart_txd
//   corner bytes first, then random bytes written faster than the line can send,
//   so the TX FIFO fills up and the driver has to wait for space.
class tx_test extends base_test;
  int num_pkt = 40;

  function new(virtual uart_if vif);
    super.new(vif);
    void'($value$plusargs("NUM_PKT=%d", num_pkt));
  endfunction

  virtual task run_scenario();
    env.stim.send_tx(8'h00);
    env.stim.send_tx(8'hFF);
    env.stim.send_tx(8'h55);
    env.stim.send_tx(8'hAA);
    env.stim.gen_tx(num_pkt);
  endtask
endclass
