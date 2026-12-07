// packet.sv : one byte moving through the UART
//   TX : CPU writes it to TXDATA over APB, it comes out on uart_txd
//   RX : it arrives on uart_rxd, CPU reads it from RXDATA over APB
class packet;
  typedef enum bit {TX, RX} dir_e;

  dir_e     dir;
  bit [7:0] data;
  bit       bad_stop;     // RX only: stop bit sent as 0 -> framing error

  function new(dir_e dir = TX, bit [7:0] data = 8'h00, bit bad_stop = 1'b0);
    this.dir      = dir;
    this.data     = data;
    this.bad_stop = bad_stop;
  endfunction

  // random content without randomize() (no verification license needed)
  //   bad_pct: chance in percent that an RX packet gets a bad stop bit
  function void make_random(dir_e d, int bad_pct = 0);
    dir      = d;
    data     = $urandom_range(255);
    bad_stop = (d == RX) && ($urandom_range(99) < bad_pct);
  endfunction

  function packet copy();
    packet p = new(this.dir, this.data, this.bad_stop);
    return p;
  endfunction

  function void display(string tag = "");
    $display("%0t: [%s] %s data = 8'h%h%s", $time, tag, dir.name(), data,
             bad_stop ? " (bad stop bit)" : "");
  endfunction
endclass
