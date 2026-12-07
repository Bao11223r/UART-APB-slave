##############################################################
# APB UART - simulation Makefile (QuestaSim)
# Same flow as the course practice: build once, run many tests
##############################################################

#Define variables
TESTNAME     ?= tx_test
TB_NAME      ?= testbench
RADIX        ?= hexadecimal
RUNARG       ?=
TESTS         = reg_test tx_test rx_test loopback_test baud_test frame_err_test overrun_test irq_test random_test

#==============================
all: build run

build:
	vlib work
	vmap work work
	vlog -sv -f compile.f | tee compile.log
run:
	vsim -debugDB -l $(TESTNAME).log -voptargs=+acc -assertdebug -c $(TB_NAME) -do "log -r /*;run -all;" +$(TESTNAME) $(RUNARG)
wave:
	vsim -i -view vsim.wlf -do "add wave vsim:/$(TB_NAME)/*; radix -$(RADIX)" &
regress: build
	@rm -f regress.log
	@for t in $(TESTS); do \
	  $(MAKE) --no-print-directory run TESTNAME=$$t > /dev/null; \
	  if grep -q "TEST PASSED" $$t.log && ! grep -q "^# \*\* Error" $$t.log; then echo "PASS  $$t" | tee -a regress.log; \
	  else echo "FAIL  $$t" | tee -a regress.log; fi; \
	done
clean:
	rm -rf work
	rm -rf vsim.dbg
	rm -rf *.ini
	rm -rf *.log
	rm -rf *.wlf
	rm -rf transcript
help:
	@echo ""
	@echo "****************************************************"
	@echo "** make build  : compile the design and testbench"
	@echo "** make run    : run simulation (TESTNAME=tx_test)"
	@echo "** make all    : compile and run simulation"
	@echo "** make regress: run all tests, result in regress.log"
	@echo "** make wave   : open waveform"
	@echo "** make clean  : clean all compiled data"
	@echo "** example     : make run TESTNAME=random_test RUNARG=+NUM_PKT=300"
	@echo "****************************************************"
	@echo ""
