// monitor.sv : watch the DUT pins and send what really happened to the scoreboard
//   thread 1 : decode 8N1 frames on uart_txd            -> TX packets
//   thread 2 : catch successful APB reads of RXDATA      -> RX packets
class monitor;
  virtual uart_if   vif;
  mailbox #(packet) m2s_mb;
  int               bit_cycles;

  function new(virtual uart_if vif, mailbox #(packet) m2s_mb);
    this.vif    = vif;
    this.m2s_mb = m2s_mb;
    bit_cycles  = 16 * (26 + 1);
  endfunction

  task run();
    wait (vif.rst_n === 1'b1);
    fork
      watch_txd();
      watch_apb_rx();
    join
  endtask

  task watch_txd();
    packet    pkt;
    bit [7:0] data;
    bit       stop;
    forever begin
      @(negedge vif.uart_txd);                       // start bit begins
      repeat (bit_cycles / 2) @(posedge vif.clk);    // go to the middle of the start bit
      if (vif.uart_txd !== 1'b0) continue;           // glitch, not a frame
      for (int i = 0; i < 8; i++) begin
        repeat (bit_cycles) @(posedge vif.clk);
        data[i] = vif.uart_txd;
      end
      repeat (bit_cycles) @(posedge vif.clk);
      stop = vif.uart_txd;
      pkt = new(packet::TX, data, !stop);
      pkt.display("monitor");
      m2s_mb.put(pkt);
    end
  endtask

  task watch_apb_rx();
    packet pkt;
    forever begin
      @(posedge vif.clk);
      if (vif.psel && vif.penable && !vif.pwrite && vif.pready &&
          vif.paddr == ADDR_RXDATA && !vif.pslverr) begin
        pkt = new(packet::RX, vif.prdata[7:0]);
        pkt.display("monitor");
        m2s_mb.put(pkt);
      end
    end
  endtask
endclass
