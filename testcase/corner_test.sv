// corner_test.sv : corner cases that the first code-coverage run showed as never hit
//   1. a short low glitch on uart_rxd must be rejected (RX START -> IDLE)
//   2. TX FIFO: APB write in the same cycle as the transmitter pops a byte
//   3. RX FIFO: APB read of RXDATA in the same cycle as the receiver pushes a byte
//   Cases 2 and 3 do not know the exact cycle, they sweep the timing over a window
//   around it, so one of the iterations lands on it. The baud divider runs freely, so
//   the pop/push moves by a cycle or two with the tick phase: the sweep is repeated
//   for every phase (ph = 0..BAUD_DIV). Data is checked by the scoreboard.
class corner_test extends base_test;
  function new(virtual uart_if vif);
    super.new(vif);
  endfunction

  // poll STATUS until TX FIFO empty and transmitter idle
  task wait_tx_idle();
    bit [31:0] st;
    repeat (100) begin
      read_reg(ADDR_STATUS, st);
      if (st[1] && !st[4]) return;          // TX_EMPTY && !TX_BUSY
      wait_bits(1);
    end
    void'(env.sb.check("TX idle again", 1, 0));
  endtask

  task glitch_case();
    bit [7:0] b;
    bit       ok;
    $display("%0t: [corner_test] 1. glitch on uart_rxd", $time);
    @(posedge vif.clk);
    vif.uart_rxd <= 1'b0;                    // 1/4 bit low, then high again
    repeat (env.drv.bit_cycles / 4) @(posedge vif.clk);
    vif.uart_rxd <= 1'b1;
    wait_bits(12);                           // longer than a whole frame
    check_reg(ADDR_STATUS, 32'h08, "glitch: RX_EMPTY, RX not busy", 32'h28);
    check_reg(ADDR_INT_STATUS, 32'h0, "glitch: no FRAME_ERR", 32'h8);
    b = $urandom_range(255);                 // receiver still works afterwards
    expect_rx(b);
    env.drv.send_serial(b);
    env.drv.read_rx_byte(b, ok);
  endtask

  task tx_push_pop_case();
    int frame = 10 * env.drv.bit_cycles;
    $display("%0t: [corner_test] 2. TX FIFO write while the transmitter pops", $time);
    for (int ph = 0; ph <= baud_div; ph++)
    for (int d = -10; d <= 10; d++) begin
      bit [7:0] a = $urandom_range(255);
      bit [7:0] b = $urandom_range(255);
      bit [7:0] c = $urandom_range(255);
      wait_tx_idle();
      repeat (ph) @(posedge vif.clk);        // move the start against the baud tick
      expect_tx(a); write_reg(ADDR_TXDATA, a); // a starts at once
      expect_tx(b); write_reg(ADDR_TXDATA, b); // b waits in the FIFO
      repeat (frame - 6 + d) @(posedge vif.clk);
      expect_tx(c); write_reg(ADDR_TXDATA, c); // lands around the pop of b
    end
    wait_tx_idle();
  endtask

  task rx_push_pop_case();
    bit [31:0] data;
    bit [7:0]  b;
    bit        ok;
    int        push_at = 9 * env.drv.bit_cycles + env.drv.bit_cycles / 2;
    env.drv.auto_read = 1'b0;
    $display("%0t: [corner_test] 3. RXDATA read while the receiver pushes", $time);
    for (int ph = 0; ph <= baud_div; ph++)
    for (int d = -10; d <= 10; d++) begin
      bit [7:0] x = $urandom_range(255);
      bit [7:0] y = $urandom_range(255);
      expect_rx(x);
      env.drv.send_serial(x);                // x is waiting in the RX FIFO
      repeat (ph) @(posedge vif.clk);
      expect_rx(y);
      fork
        env.drv.send_serial(y);
        begin
          repeat (push_at + d) @(posedge vif.clk);
          read_reg(ADDR_RXDATA, data);       // pops x, monitor checks it
        end
      join
      env.drv.read_rx_byte(b, ok);           // pops y
      check_reg(ADDR_STATUS, 32'h08, "RX FIFO empty after each pair", 32'h08);
    end
    env.drv.auto_read = 1'b1;
  endtask

  virtual task run_scenario();
    glitch_case();
    tx_push_pop_case();
    rx_push_pop_case();
  endtask
endclass
