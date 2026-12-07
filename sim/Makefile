##############################################################
# APB UART - simulation Makefile (QuestaSim)
# Same flow as the course practice: build once, run many tests
##############################################################

#Define variables
TESTNAME     ?= tx_test
TB_NAME      ?= testbench
RADIX        ?= hexadecimal
RUNARG       ?=
SEED         ?= 1
LOG          ?= $(TESTNAME).log
DEFINES      ?=
NSEED        ?= 10
TESTS         = reg_test tx_test rx_test loopback_test baud_test frame_err_test overrun_test irq_test random_test baud_tol_test corner_test
BUGS          = BUG_TX_MSB_FIRST BUG_RX_EARLY_SAMPLE BUG_NO_FRAME_ERR BUG_FIFO_FULL_EARLY \
                BUG_BAUD_OFF_BY_ONE BUG_NO_OVERRUN BUG_NO_RX_EMPTY_ERR BUG_IRQ_NO_MASK \
                BUG_FIFO_RW_SAME_CYCLE BUG_RX_NO_GLITCH_FILTER

#==============================
all: build run

build:
	vlib work
	vmap work work
	vlog -sv $(DEFINES) -f compile.f | tee compile.log
run:
	vsim -debugDB -l $(LOG) -voptargs=+acc -assertdebug -c $(TB_NAME) -sv_seed $(SEED) -do "log -r /*;run -all;" +$(TESTNAME) $(RUNARG)
wave:
	vsim -i -view vsim.wlf -do "add wave vsim:/$(TB_NAME)/*; radix -$(RADIX)" &

# every test once (seed 1), result in regress.log
regress: build
	@rm -f regress.log
	@for t in $(TESTS); do \
	  $(MAKE) --no-print-directory run TESTNAME=$$t > /dev/null; \
	  if grep -q "TEST PASSED" $$t.log && ! grep -q "^# \*\* Error" $$t.log; then echo "PASS  $$t" | tee -a regress.log; \
	  else echo "FAIL  $$t" | tee -a regress.log; fi; \
	done

# every test with seeds 1..NSEED, result in seeds.log
seeds: build
	@mkdir -p seed_logs; rm -f seeds.log
	@for s in $$(seq 1 $(NSEED)); do for t in $(TESTS); do \
	  $(MAKE) --no-print-directory run TESTNAME=$$t SEED=$$s LOG=seed_logs/$${t}_$$s.log > /dev/null; \
	  if grep -q "TEST PASSED" seed_logs/$${t}_$$s.log && ! grep -q "^# \*\* Error" seed_logs/$${t}_$$s.log; \
	  then echo "PASS  $$t seed=$$s" >> seeds.log; else echo "FAIL  $$t seed=$$s" | tee -a seeds.log; fi; \
	done; done
	@echo "seeds: $$(grep -c PASS seeds.log) passed, $$(grep -c FAIL seeds.log) failed"

# compile with each injected bug and check that at least one test fails, result in bugs.log
bugs:
	@mkdir -p bug_logs; rm -f bugs.log
	@for b in $(BUGS); do \
	  $(MAKE) --no-print-directory build DEFINES=+define+$$b > /dev/null 2>&1; failed=""; \
	  for t in $(TESTS); do \
	    $(MAKE) --no-print-directory run TESTNAME=$$t LOG=bug_logs/$${b}_$$t.log > /dev/null 2>&1; \
	    if ! grep -q "TEST PASSED" bug_logs/$${b}_$$t.log || grep -q "^# \*\* Error" bug_logs/$${b}_$$t.log; then failed="$$failed $$t"; fi; \
	  done; \
	  if [ -n "$$failed" ]; then echo "CAUGHT  $$b :$$failed" | tee -a bugs.log; \
	  else echo "MISSED  $$b" | tee -a bugs.log; fi; \
	done
	@$(MAKE) --no-print-directory build > /dev/null 2>&1
# code coverage: RTL compiled with +cover, every test saves a UCDB, merged report in cov_report.txt
cov:
	@rm -rf cov_work cov_ucdb; mkdir -p cov_ucdb
	vlib cov_work > /dev/null
	vlog -work cov_work -sv +cover=bcesf -f rtl.f | tee compile_cov.log
	vlog -work cov_work -sv -f tb.f | tee -a compile_cov.log
	@for t in $(TESTS); do \
	  vsim -c -lib cov_work -coverage $(TB_NAME) -sv_seed $(SEED) +$$t \
	    -do "coverage save -onexit cov_ucdb/$$t.ucdb; run -all; quit -f" > cov_ucdb/$$t.log 2>&1; \
	  echo "ran $$t"; \
	done
	vcover merge -out cov_ucdb/merged.ucdb cov_ucdb/*_test.ucdb > /dev/null
	vcover report -summary cov_ucdb/merged.ucdb | tee cov_report.txt
	vcover report -details -zeros cov_ucdb/merged.ucdb > cov_holes.txt
clean:
	rm -rf work
	rm -rf vsim.dbg
	rm -rf *.ini
	rm -rf *.log
	rm -rf *.wlf
	rm -rf transcript seed_logs bug_logs cov_work cov_ucdb cov_*.txt
help:
	@echo ""
	@echo "****************************************************"
	@echo "** make build  : compile the design and testbench"
	@echo "** make run    : run simulation (TESTNAME=tx_test SEED=1)"
	@echo "** make all    : compile and run simulation"
	@echo "** make regress: run all tests, result in regress.log"
	@echo "** make seeds  : all tests x NSEED seeds, result in seeds.log"
	@echo "** make bugs   : bug-injection campaign, result in bugs.log"
	@echo "** make cov    : code coverage of all tests, cov_report.txt"
	@echo "** make wave   : open waveform"
	@echo "** make clean  : clean all compiled data"
	@echo "** example     : make run TESTNAME=random_test SEED=7 RUNARG=+NUM_PKT=300"
	@echo "****************************************************"
	@echo ""
