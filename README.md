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
└── test            base_test + 11 tests, picked at run time with +TESTNAME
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
| `baud_tol_test` | Far-end UART 3.5 % slow and 3.5 % fast; receiver must still sample correctly |
| `corner_test` | Glitch on `uart_rxd`; FIFO push and pop in the same cycle (written after the first coverage run) |

The full list of cases with expected results is in
[doc/verification_plan.md](doc/verification_plan.md).

## Running (QuestaSim)

```sh
cd sim
make build                                  # vlib/vmap + vlog -f compile.f
make run TESTNAME=tx_test                   # vsim -c ... +tx_test, log in tx_test.log
make run TESTNAME=random_test RUNARG=+NUM_PKT=300
make regress                                # every test, PASS/FAIL list in regress.log
make seeds NSEED=10                         # every test x 10 seeds, result in seeds.log
make bugs                                   # bug-injection campaign, result in bugs.log
make cov                                    # code coverage of every test, cov_report.txt + cov_holes.txt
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
testcase/   base_test, the eleven tests, test_pkg
sim/        Makefile, compile.f, rtl.f, tb.f
doc/        spec, verification plan, figures (img/gen_diagrams.py regenerates them)
```

## Results

All runs: QuestaSim (Intel Starter edition) on the course server. Compile: 0 errors, 0 warnings.

### Regression (seed 1, `make regress`)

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
| baud_tol_test | PASS | 26 | far-end UART at +3.5 % and −3.5 % |
| corner_test | PASS | 2670 | glitch, FIFO push + pop in one cycle (168 timing points) |

### Multiple seeds (`make seeds`, seeds 1–10)

110 runs (11 tests × 10 seeds): **110 PASS, 0 FAIL**.

### Bug injection (`make bugs`)

Each bug is compiled in with `+define+BUG_...`. A bug is caught when at least one test fails.

| Bug | What is wrong | Caught by |
| --- | --- | --- |
| `BUG_TX_MSB_FIRST` | transmitter sends MSB first | reg, tx, loopback, baud, random |
| `BUG_RX_EARLY_SAMPLE` | receiver samples at 1/4 of each bit instead of the middle | **baud_tol_test** (24 errors) |
| `BUG_NO_FRAME_ERR` | stop bit never checked | frame_err, irq, random |
| `BUG_FIFO_FULL_EARLY` | FIFO reports full at 15 entries | reg, overrun, irq |
| `BUG_BAUD_OFF_BY_ONE` | baud tick period is BAUD_DIV instead of BAUD_DIV + 1 | tx, rx, baud, frame_err, overrun, irq, random |
| `BUG_NO_OVERRUN` | lost byte not flagged | overrun, irq |
| `BUG_NO_RX_EMPTY_ERR` | no PSLVERR on an empty RX read | reg |
| `BUG_IRQ_NO_MASK` | INT_EN ignored | irq |
| `BUG_FIFO_RW_SAME_CYCLE` | FIFO count wrong when push and pop happen in the same cycle | **corner_test** only |
| `BUG_RX_NO_GLITCH_FILTER` | receiver does not re-check the start bit, a glitch becomes a byte | **corner_test** only |

**10 / 10 caught.** The first campaign caught 7. `BUG_RX_EARLY_SAMPLE` slipped through
because the driver sent bits with perfect timing: sampling at a quarter bit still lands
inside the right bit. That led to `baud_tol_test`, where the far-end UART runs 3.5 % slow
and then 3.5 % fast, as real oscillators do. A centred sampler keeps about ±4.5 % of margin
over a frame and passes. The early sampler drifts into the neighbouring bit and fails.

Data-pattern coverage: every bin for both directions is hit across the suite.

### Code coverage (`make cov`)

RTL compiled with `+cover=bcesf`, every test saves a UCDB, `vcover merge` + `vcover report`.

| Metric | First run (10 tests) | After `corner_test` |
| --- | --- | --- |
| Statements | 98.54 % | 98.54 % |
| Branches | 97.36 % | 98.24 % |
| Conditions | 83.33 % | **100 %** |
| Expressions | 94.23 % | 94.23 % |
| FSM states | 100 % | 100 % |
| FSM transitions | 66.66 % | 75.00 % |
| Assertions | 100 % | 100 % |
| **Total** | **91.44 %** | **95.14 %** |

The first report pointed at three things no test had done:

- a short low pulse on `uart_rxd` (the receiver's "it was only a glitch" path, RX START → IDLE);
- the TX FIFO written in the same cycle the transmitter pops it;
- the RX FIFO read over APB in the same cycle the receiver pushes into it.

`corner_test` covers them. The exact cycle of a pop or push is not known from outside, and it
moves by a cycle or two with the phase of the free-running baud tick, so the test sweeps the
write/read time over ±10 cycles for every tick phase. The first version swept ±12 cycles at
one phase and still missed: the pop jumped over the write. Two new injected bugs
(`BUG_FIFO_RW_SAME_CYCLE`, `BUG_RX_NO_GLITCH_FILTER`) pass the other ten tests and fail
only `corner_test`, which shows the new coverage is real checking and not just toggled code.

What is still not covered, and why:

| Hole | Reason |
| --- | --- |
| FIFO `wr_en` while full, `rd_en` while empty | Unreachable in this design: the register block refuses the access (PSLVERR) before it gets to the FIFO. A stand-alone FIFO test would hit it. |
| `default:` branch of the TX and RX state machines | Unreachable: 2-bit state, all four values decoded. |
| TX/RX state → IDLE by reset in the middle of a frame | The testbench applies reset only at time 0. Candidate for a reset-on-the-fly test. |

The testbench avoids `randomize()`, `constraint` and `covergroup` because the Starter
edition has no verification license (code coverage works): random data comes from `$urandom_range` and coverage
is counted in the scoreboard.
