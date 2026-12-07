// driver.sv : get packets from the stimulus and drive the DUT
//   TX packet : APB write to TXDATA (if the TX FIFO is full, poll STATUS and retry)
//   RX packet : drive one 8N1 frame on uart_rxd, then (auto_read = 1) wait until
//               the byte is in the RX FIFO and read RXDATA over APB
//   apb_write / apb_read are also used directly by the tests.
class driver;
  virtual uart_if   vif;
  mailbox #(packet) s2d_mb;
  semaphore         apb_lock;      // tests and run() may both use the APB bus
  int               bit_cycles;    // clock cycles per UART bit = 16 * (BAUD_DIV + 1)
  bit               auto_read;     // read RXDATA after each RX frame
  bit               busy;
  int               skew_ppt;      // sender baud error in 1/1000: +35 = bits 3.5 % longer

  function new(virtual uart_if vif, mailbox #(packet) s2d_mb);
    this.vif      = vif;
    this.s2d_mb   = s2d_mb;
    this.apb_lock = new(1);
    bit_cycles    = 16 * (26 + 1);
    auto_read     = 1'b1;
    busy          = 1'b0;
    skew_ppt      = 0;
  endfunction

  // idle values, called before reset is released
  task init();
    vif.psel     <= 1'b0;
    vif.penable  <= 1'b0;
    vif.pwrite   <= 1'b0;
    vif.paddr    <= '0;
    vif.pwdata   <= '0;
    vif.uart_rxd <= 1'b1;
  endtask

  // ---------------- APB ----------------
  task apb_write(bit [7:0] addr, bit [31:0] data, output bit err);
    apb_lock.get();
    @(posedge vif.clk);                 // SETUP
    vif.psel    <= 1'b1;
    vif.penable <= 1'b0;
    vif.pwrite  <= 1'b1;
    vif.paddr   <= addr;
    vif.pwdata  <= data;
    @(posedge vif.clk);                 // ACCESS
    vif.penable <= 1'b1;
    @(posedge vif.clk);
    while (vif.pready !== 1'b1) @(posedge vif.clk);
    err = vif.pslverr;
    vif.psel    <= 1'b0;
    vif.penable <= 1'b0;
    apb_lock.put();
  endtask

  task apb_read(bit [7:0] addr, output bit [31:0] data, output bit err);
    apb_lock.get();
    @(posedge vif.clk);
    vif.psel    <= 1'b1;
    vif.penable <= 1'b0;
    vif.pwrite  <= 1'b0;
    vif.paddr   <= addr;
    @(posedge vif.clk);
    vif.penable <= 1'b1;
    @(posedge vif.clk);
    while (vif.pready !== 1'b1) @(posedge vif.clk);
    data = vif.prdata;
    err  = vif.pslverr;
    vif.psel    <= 1'b0;
    vif.penable <= 1'b0;
    apb_lock.put();
  endtask

  // ---------------- serial line ----------------
  task send_serial(bit [7:0] data, bit bad_stop = 1'b0);
    int bc;
    bc = bit_cycles * (1000 + skew_ppt) / 1000;        // bit time of the (imperfect) sender
    @(posedge vif.clk);
    vif.uart_rxd <= 1'b0;                              // start bit
    repeat (bc) @(posedge vif.clk);
    for (int i = 0; i < 8; i++) begin                  // data, LSB first
      vif.uart_rxd <= data[i];
      repeat (bc) @(posedge vif.clk);
    end
    vif.uart_rxd <= bad_stop ? 1'b0 : 1'b1;            // stop bit
    repeat (bc) @(posedge vif.clk);
    vif.uart_rxd <= 1'b1;                              // one idle bit
    repeat (bc) @(posedge vif.clk);
  endtask

  // wait until STATUS[3] RX_EMPTY = 0, then read RXDATA
  task read_rx_byte(output bit [7:0] data, output bit ok);
    bit [31:0] st;
    bit        err;
    ok = 1'b0;
    repeat (200) begin
      apb_read(ADDR_STATUS, st, err);
      if (!st[3]) begin
        apb_read(ADDR_RXDATA, st, err);
        data = st[7:0];
        ok   = !err;
        return;
      end
      repeat (bit_cycles / 4) @(posedge vif.clk);
    end
    $error("%0t: [driver] timeout waiting for RX data", $time);
  endtask

  // ---------------- main loop ----------------
  task run();
    packet     pkt;
    bit        err;
    bit [31:0] st;
    bit [7:0]  rx_byte;
    bit        ok;
    forever begin
      s2d_mb.get(pkt);
      busy = 1'b1;
      if (pkt.dir == packet::TX) begin
        apb_write(ADDR_TXDATA, {24'h0, pkt.data}, err);
        while (err) begin                               // TX FIFO full: wait and retry
          repeat (bit_cycles) @(posedge vif.clk);
          apb_write(ADDR_TXDATA, {24'h0, pkt.data}, err);
        end
        $display("%0t: [driver] wrote TXDATA = 8'h%h", $time, pkt.data);
      end else begin
        $display("%0t: [driver] sending 8'h%h on uart_rxd%s", $time, pkt.data,
                 pkt.bad_stop ? " with a bad stop bit" : "");
        send_serial(pkt.data, pkt.bad_stop);
        if (auto_read && !pkt.bad_stop) read_rx_byte(rx_byte, ok);
      end
      busy = 1'b0;
    end
  endtask
endclass
