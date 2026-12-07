// baud_tol_test.sv : the far-end UART is never exactly on frequency.
//   RX frames are sent 3.5 % slower and 3.5 % faster than BAUD_DIV says.
//   Sampling in the middle of each bit leaves about +/-4.5 % of margin over a frame,
//   so the DUT must still receive every byte. A receiver that samples off-centre fails here.
class baud_tol_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
    baud_div = 26;                    // 432 clocks per bit: fine timing resolution
  endfunction

  virtual task run_scenario();
    int skews[$] = {35, -35};
    foreach (skews[i]) begin
      $display("===== baud_tol_test: sender bit time %0s%0d.%0d %%",
               skews[i] < 0 ? "-" : "+", (skews[i] < 0 ? -skews[i] : skews[i]) / 10,
               (skews[i] < 0 ? -skews[i] : skews[i]) % 10);
      env.drv.skew_ppt = skews[i];
      env.stim.send_rx(8'h00);       // all-zero data: worst case for a late stop-bit sample
      env.stim.send_rx(8'hFF);
      env.stim.gen_rx(10);
      env.wait_done();
    end
    env.drv.skew_ppt = 0;
  endtask
endclass
