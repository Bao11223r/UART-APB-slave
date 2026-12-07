# APB UART — specification

A UART peripheral with an APB3 slave interface. One clock domain, 8N1 frames,
16-byte FIFOs in each direction, a programmable baud rate and four interrupt sources.

## Pins

![apb_uart_top pinout](img/pinout.svg)

| Pin | Dir | Width | Description |
| --- | --- | --- | --- |
| `clk` | in | 1 | System clock (50 MHz in the testbench) |
| `rst_n` | in | 1 | Active-low asynchronous reset |
| `psel` | in | 1 | APB select |
| `penable` | in | 1 | APB ACCESS phase |
| `pwrite` | in | 1 | 1 = write, 0 = read |
| `paddr` | in | 8 | Byte address |
| `pwdata` | in | 32 | Write data |
| `prdata` | out | 32 | Read data |
| `pready` | out | 1 | Tied to 1, no wait states |
| `pslverr` | out | 1 | Error response (see register map) |
| `uart_txd` | out | 1 | Serial output, idles high |
| `uart_rxd` | in | 1 | Serial input, idles high; synchronised inside |
| `irq` | out | 1 | `\|(INT_STATUS & INT_EN)`, level |

## Block diagram

![apb_uart_top block diagram](img/block_diagram.svg)

| Module | Function |
| --- | --- |
| `apb_uart_regs` | APB3 decode, registers, error response, interrupt logic |
| `uart_baud_gen` | Pulse `tick` every `BAUD_DIV + 1` clocks (16 × baud rate) |
| `sync_fifo` ×2 | 16 × 8-bit TX and RX FIFOs, show-ahead read |
| `uart_tx` | 8N1 transmitter, 16 ticks per bit, LSB first |
| `uart_rx` | 8N1 receiver: 2-flop synchroniser, start bit on a falling edge, confirmed after 8 ticks, data and stop bits sampled every 16 ticks |

## Frame format and baud rate

![8N1 frame](img/uart_frame.svg)

```
baud rate = f_clk / (16 × (BAUD_DIV + 1))
```

| f_clk | BAUD_DIV | Baud rate | Error vs. standard |
| --- | --- | --- | --- |
| 50 MHz | 26 (reset) | 115 741 | +0.47 % of 115 200 |
| 50 MHz | 325 | 9 586 | −0.15 % of 9 600 |
| 50 MHz | 3 (testbench) | 781 250 | — (fast simulation) |

## Register map

| Offset | Name | Access | Reset | Bits |
| --- | --- | --- | --- | --- |
| 0x00 | TXDATA | WO | — | [7:0] byte to send. Write pushes into the TX FIFO. **PSLVERR** if the FIFO is full (byte dropped). Reads return 0. |
| 0x04 | RXDATA | RO | — | [7:0] oldest received byte. Read pops the RX FIFO. **PSLVERR** if the FIFO is empty (returns 0). |
| 0x08 | STATUS | RO | 0x0000_000A | [0] TX_FULL, [1] TX_EMPTY, [2] RX_FULL, [3] RX_EMPTY, [4] TX_BUSY, [5] RX_BUSY, [12:8] TX_COUNT, [20:16] RX_COUNT |
| 0x0C | CTRL | RW | 0x0000_0003 | [0] TX_EN, [1] RX_EN, [2] LOOPBACK |
| 0x10 | BAUD_DIV | RW | 0x0000_001A | [15:0] divisor |
| 0x14 | INT_EN | RW | 0x0000_0000 | [3:0] enable for INT_STATUS[3:0] |
| 0x18 | INT_STATUS | RO / W1C | 0x0000_0001 | [0] TX_EMPTY (level), [1] RX_AVAIL (level), [2] RX_OVERRUN (W1C), [3] FRAME_ERR (W1C) |

Any other address returns **PSLVERR**. Writes to read-only registers are ignored.

## Behaviour

- **TX_EN = 0**: bytes stay in the TX FIFO. The frame in progress is completed.
- **RX_EN = 0**: the receiver sees an idle line.
- **LOOPBACK = 1**: the transmitter output feeds the receiver; `uart_txd` stays high.
- **Framing error**: if the stop bit is sampled as 0, the byte is dropped and FRAME_ERR is set.
  The receiver waits for the line to go high before it looks for a new start bit.
- **Overrun**: if a byte completes while the RX FIFO is full, the byte is dropped and
  RX_OVERRUN is set. A read in the same cycle does not save it.
- **Sticky bits**: when a new event and a W1C clear happen in the same cycle, the event wins.
- **Changing BAUD_DIV**: do it while TX and RX are idle (STATUS.TX_BUSY = RX_BUSY = 0).
