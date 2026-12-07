// base_test.sv : common test flow. Child tests override run_scenario()
//   (and configure() when they need a different setup).
class base_test;
  virtual uart_if vif;
  environment     env;
  int             baud_div;     // small divisor keeps simulation fast: 16*(3+1) = 64 clk/bit

  function new(virtual uart_if vif);
    this.vif = vif;
    env      = new(vif);
    baud_div = 3;
  endfunction

  // ---------- helpers for directed checks ----------
  task write_reg(bit [7:0] addr, bit [31:0] data, bit exp_err = 1'b0);
    bit err;
    env.drv.apb_write(addr, data, err);
    void'(env.sb.check($sformatf("PSLVERR on write 0x%02h", addr), exp_err, err));
  endtask

  task read_reg(bit [7:0] addr, output bit [31:0] data, input bit exp_err = 1'b0);
    bit err;
    env.drv.apb_read(addr, data, err);
    void'(env.sb.check($sformatf("PSLVERR on read 0x%02h", addr), exp_err, err));
  endtask

  task check_reg(bit [7:0] addr, bit [31:0] exp, string name, bit [31:0] mask = 32'hFFFF_FFFF);
    bit [31:0] data;
    read_reg(addr, data);
    void'(env.sb.check(name, exp & mask, data & mask));
  endtask

  // tell the scoreboard about a byte the test moves itself (not through the stimulus)
  task expect_tx(bit [7:0] data);
    packet p = new(packet::TX, data);
    env.s2s_mb.put(p);
  endtask

  task expect_rx(bit [7:0] data);
    packet p = new(packet::RX, data);
    env.s2s_mb.put(p);
  endtask

  task wait_bits(int n);
    repeat (n * env.drv.bit_cycles) @(posedge vif.clk);
  endtask

  // ---------- test flow ----------
  virtual task configure();
    write_reg(ADDR_BAUD_DIV, baud_div);
    env.set_baud_div(baud_div);
    write_reg(ADDR_CTRL, 32'h3);           // TX_EN | RX_EN
  endtask

  virtual task run_scenario();
  endtask

  task run();
    env.run();
    wait (vif.rst_n === 1'b1);
    repeat (5) @(posedge vif.clk);
    configure();
    run_scenario();
    env.wait_done();
    env.sb.report();
  endtask
endclass
