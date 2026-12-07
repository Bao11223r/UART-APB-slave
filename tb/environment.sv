// environment.sv : creates the components and connects them with mailboxes
//
//   stimulus --s2d_mb--> driver --> [ DUT ] --> monitor --m2s_mb--> scoreboard
//       \_____________________s2s_mb____________________________________/
class environment;
  virtual uart_if   vif;
  mailbox #(packet) s2d_mb;
  mailbox #(packet) s2s_mb;
  mailbox #(packet) m2s_mb;
  stimulus          stim;
  driver            drv;
  monitor           mon;
  scoreboard        sb;

  function new(virtual uart_if vif);
    this.vif = vif;
    s2d_mb = new();
    s2s_mb = new();
    m2s_mb = new();
    stim = new(s2d_mb, s2s_mb);
    drv  = new(vif, s2d_mb);
    mon  = new(vif, m2s_mb);
    sb   = new(s2s_mb, m2s_mb);
  endfunction

  task run();
    fork
      drv.run();
      mon.run();
      sb.run();
    join_none
  endtask

  // keep driver and monitor in step with the BAUD_DIV register
  function void set_baud_div(int div);
    drv.bit_cycles = 16 * (div + 1);
    mon.bit_cycles = 16 * (div + 1);
  endfunction

  // wait until every packet has been driven and checked (or timeout)
  task wait_done(int timeout_bits = 2000);
    int waited = 0;
    while ((s2d_mb.num() != 0 || drv.busy || sb.pending() != 0) && waited < timeout_bits) begin
      repeat (drv.bit_cycles) @(posedge vif.clk);
      waited++;
    end
    repeat (2 * drv.bit_cycles) @(posedge vif.clk);
  endtask
endclass
