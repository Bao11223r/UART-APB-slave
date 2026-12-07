# Makefile for QuestaSim / ModelSim (compile once, run many tests)
#   make build                      compile
#   make run TESTNAME=tx_test       run one test (no recompile)
#   make regress                    run every test, summary in log/summary.txt
#   make run TESTNAME=rx_test SEED=123 COV=1
#   make run TESTNAME=random_test PLUSARGS=+NUM_PKT=300
TESTNAME ?= tx_test
SEED     ?= 1
COV      ?= 0
PLUSARGS ?=
TESTS     = reg_test tx_test rx_test loopback_test baud_test frame_err_test overrun_test irq_test random_test

ifeq ($(COV),1)
  VLOG_COV = +cover=bcesf
  VSIM_COV = -coverage
  COV_DO   = coverage save -onexit cov/$(TESTNAME).ucdb;
endif

all: clean build run

build:
	@mkdir -p log
	vlib work
	vlog -sv $(VLOG_COV) -f tb.f -l log/compile.log

run:
	@mkdir -p log cov
	vsim -c testbench $(VSIM_COV) -sv_seed $(SEED) +TESTNAME=$(TESTNAME) $(PLUSARGS) \
	     -do "$(COV_DO) run -all; quit -f" -l log/$(TESTNAME).log

regress: build
	@mkdir -p log
	@rm -f log/summary.txt
	@for t in $(TESTS); do \
	  $(MAKE) --no-print-directory run TESTNAME=$$t > /dev/null; \
	  if grep -q "TEST PASSED" log/$$t.log && ! grep -q "^\*\* Error" log/$$t.log; then echo "PASS  $$t" | tee -a log/summary.txt; \
	  else echo "FAIL  $$t" | tee -a log/summary.txt; fi; \
	done

cov_report:
	vcover merge cov/all.ucdb cov/*.ucdb
	vcover report -details -html -output cov/html cov/all.ucdb

wave:
	vsim testbench +TESTNAME=$(TESTNAME) -do "add wave -r /testbench/*; run -all"

clean:
	rm -rf work transcript *.wlf log cov
