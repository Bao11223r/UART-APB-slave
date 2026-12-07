// random_test.sv : random mix of TX and RX bytes (about 10 % RX frames with a bad stop bit)
//   TX bytes are transmitted while RX frames are being received: both directions run at once.
class random_test extends base_test;
  int num_pkt = 100;

  function new(virtual uart_if vif);
    super.new(vif);
    void'($value$plusargs("NUM_PKT=%d", num_pkt));
  endfunction

  virtual task run_scenario();
    env.stim.gen_random(num_pkt);
  endtask
endclass
