// stimulus.sv : create packets, send them to the driver (s2d_mb)
//               and a copy to the scoreboard (s2s_mb)
class stimulus;
  mailbox #(packet) s2d_mb;
  mailbox #(packet) s2s_mb;

  function new(mailbox #(packet) s2d_mb, mailbox #(packet) s2s_mb);
    this.s2d_mb = s2d_mb;
    this.s2s_mb = s2s_mb;
  endfunction

  task send_packet(packet pkt);
    s2d_mb.put(pkt);
    s2s_mb.put(pkt.copy());
    pkt.display("stimulus");
  endtask

  // one byte from the CPU to the serial line
  task send_tx(bit [7:0] data);
    packet pkt = new(packet::TX, data);
    send_packet(pkt);
  endtask

  // one byte from the serial line to the CPU
  task send_rx(bit [7:0] data, bit bad_stop = 1'b0);
    packet pkt = new(packet::RX, data, bad_stop);
    send_packet(pkt);
  endtask

  task gen_tx(int num_pkt);
    repeat (num_pkt) begin
      packet pkt = new();
      pkt.make_random(packet::TX);
      send_packet(pkt);
    end
  endtask

  // allow_bad_stop = 1: about 10 % of the frames get a bad stop bit
  task gen_rx(int num_pkt, bit allow_bad_stop = 1'b0);
    repeat (num_pkt) begin
      packet pkt = new();
      pkt.make_random(packet::RX, allow_bad_stop ? 10 : 0);
      send_packet(pkt);
    end
  endtask

  // random mix of TX and RX bytes (RX with ~10 % bad stop bits)
  task gen_random(int num_pkt);
    repeat (num_pkt) begin
      packet pkt = new();
      if ($urandom_range(1)) pkt.make_random(packet::TX);
      else                   pkt.make_random(packet::RX, 10);
      send_packet(pkt);
    end
  endtask
endclass
