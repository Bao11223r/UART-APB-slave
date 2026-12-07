// baud_test.sv : the same traffic at several BAUD_DIV values (changed while idle)
class baud_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  virtual task run_scenario();
    int divs[$] = {0, 1, 7, 26};
    foreach (divs[i]) begin
      $display("===== baud_test: BAUD_DIV = %0d (%0d clocks per bit)", divs[i], 16 * (divs[i] + 1));
      write_reg(ADDR_BAUD_DIV, divs[i]);
      env.set_baud_div(divs[i]);
      check_reg(ADDR_BAUD_DIV, divs[i], "BAUD_DIV");
      env.stim.gen_tx(4);
      env.stim.gen_rx(4);
      env.wait_done();
    end
  endtask
endclass
