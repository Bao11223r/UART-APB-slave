// scoreboard.sv : compare expected packets (from stimulus) with actual packets (from monitor)
//   TX and RX are checked in separate queues, in order.
//   RX packets with a bad stop bit must NOT come out: the DUT drops them.
//   check() is also used by the directed tests for register values.
class scoreboard;
  mailbox #(packet) s2s_mb;
  mailbox #(packet) m2s_mb;
  packet            exp_tx[$];
  packet            exp_rx[$];
  int               num_compared;
  int               num_error;
  int               num_dropped;     // bad-stop frames correctly not delivered

  // functional coverage of what was actually checked
  packet            cov_pkt;
  covergroup cg_packet;
    cp_dir:  coverpoint cov_pkt.dir;
    cp_data: coverpoint cov_pkt.data {
      bins zero  = {8'h00};
      bins ones  = {8'hFF};
      bins alt   = {8'h55, 8'hAA};
      bins low   = {[8'h01:8'h7F]};
      bins high  = {[8'h80:8'hFE]};
    }
    x_dir_data: cross cp_dir, cp_data;
  endgroup

  function new(mailbox #(packet) s2s_mb, mailbox #(packet) m2s_mb);
    this.s2s_mb  = s2s_mb;
    this.m2s_mb  = m2s_mb;
    num_compared = 0;
    num_error    = 0;
    num_dropped  = 0;
    cg_packet    = new();
  endfunction

  task run();
    fork
      collect_expected();
      compare_actual();
    join
  endtask

  task collect_expected();
    packet pkt;
    forever begin
      s2s_mb.get(pkt);
      if (pkt.dir == packet::TX)  exp_tx.push_back(pkt);
      else if (pkt.bad_stop)      num_dropped++;        // must not be delivered
      else                        exp_rx.push_back(pkt);
    end
  endtask

  task compare_actual();
    packet act, exp;
    forever begin
      m2s_mb.get(act);
      if (act.dir == packet::TX) begin
        if (exp_tx.size() == 0) begin
          $display("%0t: [scoreboard] ERROR: unexpected TX byte 8'h%h", $time, act.data);
          num_error++;
          continue;
        end
        exp = exp_tx.pop_front();
        if (act.bad_stop) begin
          $display("%0t: [scoreboard] ERROR: TX frame 8'h%h has a bad stop bit", $time, act.data);
          num_error++;
        end
      end else begin
        if (exp_rx.size() == 0) begin
          $display("%0t: [scoreboard] ERROR: unexpected RX byte 8'h%h", $time, act.data);
          num_error++;
          continue;
        end
        exp = exp_rx.pop_front();
      end
      void'(check($sformatf("%s byte", act.dir.name()), exp.data, act.data));
      cov_pkt = act;
      cg_packet.sample();
    end
  endtask

  // generic compare used by the scoreboard and by the directed tests
  function bit check(string what, bit [31:0] exp, bit [31:0] act);
    num_compared++;
    if (exp === act) begin
      $display("%0t: [scoreboard] PASS %s: 0x%0h", $time, what, act);
      return 1;
    end
    $display("%0t: [scoreboard] ERROR %s: expected 0x%0h, actual 0x%0h", $time, what, exp, act);
    num_error++;
    return 0;
  endfunction

  function int pending();
    return exp_tx.size() + exp_rx.size();
  endfunction

  function void report();
    if (pending() != 0) begin
      $display("[scoreboard] ERROR: %0d expected byte(s) never seen (TX %0d, RX %0d)",
               pending(), exp_tx.size(), exp_rx.size());
      num_error += pending();
    end
    $display("[scoreboard] compared %0d, errors %0d, bad-stop frames dropped %0d, coverage %0.1f%%",
             num_compared, num_error, num_dropped, cg_packet.get_coverage());
    $display("[scoreboard] %s", (num_error == 0) ? "TEST PASSED" : "TEST FAILED");
  endfunction
endclass
