# Verification plan

Testbench: class-based SystemVerilog (packet, stimulus, driver, monitor, scoreboard,
environment), tests in `testcase/` selected with `+TESTNAME`.

![Testbench architecture](img/tb_arch.svg)

## How results are checked

| Checker | What it compares |
| --- | --- |
| Scoreboard, TX queue | Every byte written to TXDATA must appear on `uart_txd`, in order, with a correct stop bit |
| Scoreboard, RX queue | Every good frame on `uart_rxd` must be read back from RXDATA, in order. Bad-stop frames must never be read |
| `scoreboard.check()` | Register values, PSLVERR and `irq` in the directed tests |
| `uart_if` assertions | APB: SETUP followed by ACCESS, PENABLE only with PSEL |
| Coverage bins (scoreboard) | Direction × data (0x00, 0xFF, 0x55/0xAA, low, high); plain counters, so no verification license is needed |

## Test cases

| ID | Feature | Scenario | Expected result | Test |
| --- | --- | --- | --- | --- |
| VP_01 | Reset | Read every register after reset | CTRL = 0x3, BAUD_DIV = 26, INT_EN = 0, INT_STATUS = 0x1, STATUS = 0xA | reg_test |
| VP_02 | Register RW | Write all ones to BAUD_DIV, INT_EN, CTRL | Only implemented bits change | reg_test |
| VP_03 | Read-only registers | Write STATUS and RXDATA | Value unchanged, RX FIFO stays empty | reg_test |
| VP_04 | Address decode | Access 0x1C, 0xFC and unaligned 0x02 | PSLVERR = 1 | reg_test |
| VP_05 | Empty read | Read RXDATA with an empty RX FIFO | PSLVERR = 1, data 0 | reg_test |
| VP_06 | TX FIFO full | TX_EN = 0, write 17 bytes | 16 accepted, 17th PSLVERR; STATUS.TX_FULL, TX_COUNT = 16 | reg_test |
| VP_07 | TX_EN | Re-enable TX after VP_06 | All 16 bytes sent in order | reg_test |
| VP_08 | Transmit | Bytes 0x00, 0xFF, 0x55, 0xAA, then 40 random bytes | Bytes on `uart_txd` match, stop bit = 1 | tx_test |
| VP_09 | TX back-pressure | Writes faster than the line rate | Driver retries on PSLVERR; no byte lost or duplicated | tx_test |
| VP_10 | Receive | Same byte set into `uart_rxd` | Bytes read from RXDATA match | rx_test |
| VP_11 | Loopback | LOOPBACK = 1, write 12 bytes, read them back | Data matches, no frame on `uart_txd` | loopback_test |
| VP_12 | Baud rate | BAUD_DIV = 0, 1, 7, 26 with TX and RX traffic | Correct data at every rate | baud_test |
| VP_13 | Framing error | Frame with stop bit = 0 between two good frames | Bad byte dropped, FRAME_ERR set, good bytes intact | frame_err_test |
| VP_14 | W1C | Write 1 to FRAME_ERR / RX_OVERRUN | Bit clears | frame_err_test, overrun_test |
| VP_15 | Overrun | 18 frames without reading | 16 kept in order, RX_FULL, RX_COUNT = 16, RX_OVERRUN set | overrun_test |
| VP_16 | IRQ mask | All sources masked | `irq` = 0 | irq_test |
| VP_17 | IRQ TX_EMPTY | Enable, fill FIFO with TX off, then drain | `irq` follows TX_EMPTY | irq_test |
| VP_18 | IRQ RX_AVAIL | Enable, receive one byte, read it | `irq` 1 then 0 | irq_test |
| VP_19 | IRQ FRAME_ERR / OVERRUN | Trigger each, then W1C | `irq` 1 then 0 | irq_test |
| VP_20 | Full duplex | Random mix of TX and RX, ~10 % bad frames | Scoreboard clean | random_test |
| VP_21 | Baud tolerance | Sender bit time +3.5 % and −3.5 %, data 0x00, 0xFF and random | Every byte received | baud_tol_test |
| VP_22 | Checker strength | 10 injected RTL bugs (`make bugs`) | Every bug makes at least one test fail | all |
| VP_23 | RX glitch | `uart_rxd` low for 1/4 bit, then a normal frame | No byte, no FRAME_ERR; next frame received | corner_test |
| VP_24 | FIFO push + pop together | TX write at the pop cycle, RXDATA read at the push cycle (swept ±10 cycles × every tick phase) | No byte lost or duplicated, FIFO empty after each pair | corner_test |
| VP_25 | Code coverage | `make cov` over all tests | Every hole either covered or explained (see README) | all |

## Not covered yet

| Item | Reason / plan |
| --- | --- |
| Changing BAUD_DIV during a frame | Spec says change only while idle; add a test if the rule is relaxed |
| Event and W1C in the same cycle | Needs cycle-exact stimulus; candidate for an assertion |
| Reset in the middle of a frame | Testbench resets only at time 0 (shows as an uncovered FSM transition) |
