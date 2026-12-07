# APB UART — RTL and SystemVerilog verification

A small UART peripheral with an APB3 interface, and a class-based SystemVerilog
testbench to verify it. The design is deliberately simple: 8N1 frames, 16-byte FIFOs
and a programmable baud rate. It still behaves like a UART you would find in a real
microcontroller: 16× oversampling on receive, framing and overrun detection, and
maskable interrupts.

![apb_uart_top block diagram](doc/img/block_diagram.svg)

## Design at a glance

| | |
| --- | --- |
| Bus | APB3 slave, 8-bit address, no wait states, PSLVERR on bad access |
| Frame | 8 data bits, no parity, 1 stop bit, LSB first |
| Baud | `f_clk / (16 × (BAUD_DIV + 1))`, 115 200 at 50 MHz after reset |
| FIFOs | 16 bytes TX, 16 bytes RX |
| Errors | framing error (bad stop bit), RX overrun, write to full TX FIFO, read of empty RX FIFO |
| Interrupts | TX FIFO empty, RX data available, overrun, framing error |
| Test modes | loopback (TX → RX inside the chip) |

Pin list, register map and timing: [doc/spec.md](doc/spec.md).

## Testbench

The testbench follows the layered structure from the ICTC Design Verification course:

```
testbench (module: clock, reset, interface, DUT)
└── test            base_test + 9 tests, picked at run time with +TESTNAME
    └── environment
        ├── stimulus    creates packets          ── s2d_mb ──► driver
        ├── driver      APB writes / reads, bit-bangs uart_rxd
        ├── monitor     decodes uart_txd, catches APB reads of RXDATA ── m2s_mb ──► scoreboard
        └── scoreboard  compares with the expected copy from stimulus (s2s_mb)
```

![Testbench architecture](doc/img/tb_arch.svg)

A `packet` is one byte travelling in one direction:

- **TX:** the CPU writes it over APB and it must come out on `uart_txd`.
- **RX:** it arrives on `uart_rxd` and the CPU must read it back over APB. An RX packet
  can carry a bad stop bit. Those must never reach the CPU.

The scoreboard keeps a separate in-order queue per direction, so TX and RX can run at the
same time.

## Tests

| Test | What it checks |
| --- | --- |
| `reg_test` | Reset values, RW bits, read-only registers, PSLVERR cases, TX FIFO full |
| `tx_test` | Corner bytes plus 40 random bytes out of `uart_txd`; driver must handle a full TX FIFO |
| `rx_test` | Corner bytes plus 40 random bytes in through `uart_rxd` |
| `loopback_test` | Internal loopback, `uart_txd` stays idle |
| `baud_test` | Traffic at BAUD_DIV = 0, 1, 7, 26 |
| `frame_err_test` | Bad stop bit: byte dropped, FRAME_ERR set and cleared (W1C) |
| `overrun_test` | 18 bytes into a 16-byte FIFO: first 16 kept, overrun flag |
| `irq_test` | Each interrupt source, masked and unmasked |
| `random_test` | Full-duplex random traffic with occasional framing errors |

The full list of cases with expected results is in
[doc/verification_plan.md](doc/verification_plan.md).

## Running (QuestaSim)

```sh
cd sim
make build                                  # vlib/vmap + vlog -f compile.f
make run TESTNAME=tx_test                   # vsim -c ... +tx_test, log in tx_test.log
make run TESTNAME=random_test RUNARG=+NUM_PKT=300
make regress                                # every test, PASS/FAIL list in regress.log
make wave                                   # open vsim.wlf
make help
```

`sim/compile.f` includes `rtl.f` (design files) and `tb.f` (testbench and test files).
A run ends with `TEST PASSED` or `TEST FAILED`, plus the scoreboard counts and functional
coverage.

## Repository layout

```
rtl/        apb_uart_top, apb_uart_regs, uart_baud_gen, uart_tx, uart_rx, sync_fifo
tb/         uart_if, packet, stimulus, driver, monitor, scoreboard, environment, uart_pkg, testbench
testcase/   base_test, the nine tests, test_pkg
sim/        Makefile, compile.f, rtl.f, tb.f
doc/        spec, verification plan, figures (img/gen_diagrams.py regenerates them)
```

## Results

QuestaSim (Intel Starter edition) on the course server, seed 1, `make regress`.
Compile: 0 errors, 0 warnings.

| Test | Result | Checks | Notes |
| --- | --- | --- | --- |
| reg_test | PASS | 74 | |
| tx_test | PASS | 46 | |
| rx_test | PASS | 46 | |
| loopback_test | PASS | 30 | |
| baud_test | PASS | 46 | BAUD_DIV 0, 1, 7, 26 |
| frame_err_test | PASS | 30 | 2 bad-stop frames correctly dropped |
| overrun_test | PASS | 27 | |
| irq_test | PASS | 41 | |
| random_test | PASS | 100 | 2 bad-stop frames correctly dropped |

Data-pattern coverage: every bin for both directions is hit across the suite
(tx_test and rx_test reach 50 % each, one direction per test).

The testbench avoids `randomize()`, `constraint` and `covergroup` because the
Starter edition has no verification license; random data comes from `$urandom_range`
and coverage is counted in the scoreboard.

Next: run more seeds, measure code coverage, and inject bugs into the RTL to confirm the
checkers catch them.
