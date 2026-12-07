// rx_test.sv : uart_rxd -> RX FIFO -> APB read
class rx_test extends base_test;
  int num_pkt = 40;

  function new(virtual uart_if vif);
    super.new(vif);
    void'($value$plusargs("NUM_PKT=%d", num_pkt));
  endfunction

  virtual task run_scenario();
    env.stim.send_rx(8'h00);
    env.stim.send_rx(8'hFF);
    env.stim.send_rx(8'h55);
    env.stim.send_rx(8'hAA);
    env.stim.gen_rx(num_pkt);
  endtask
endclass
