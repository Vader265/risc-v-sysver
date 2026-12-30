IVERILOG = iverilog
VVP = vvp
VERILATOR = verilator

FLAGS = -g2012 -Wall
LINT_FLAGS = --lint-only -Wall --timing -Wno-UNUSEDSIGNAL

RTL = \
	rtl/types.sv \
	rtl/alu.sv \
	rtl/regfile.sv \
	rtl/memory.sv \
	rtl/adder.sv \
	rtl/decoder.sv \
	rtl/we_reg.sv \
	rtl/cpu.sv \
	rtl/shift12.sv

# COCOTB
SIM = icarus
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(RTL)
DEST = test_build
COCOTB_TOPLEVEL = cpu
COCOTB_TEST_MODULES = copra.integration.autostub,verify
COCOTB_RESULTS_FILE=test_results/results.xml
WAVES = 1

export COPRA_STUB_DIR = $(PWD)/typings
export PYTHONPATH := $(PWD)/verification/python_model:$(PYTHONPATH)

TESTBENCHES = \
	verification/tests/alu_tb.sv \
	verification/tests/cpu_tb.sv \
	verification/tests/regfile_tb.sv

TESTS = alu regfile cpu

all: $(TESTS)

alu: $(RTL) $(TESTBENCHES)
	$(IVERILOG) $(FLAGS) -s alu_tb -o $(DEST)/alu_test $(RTL) verification/tests/alu_tb.sv
	$(VVP) $(DEST)/alu_test

regfile: $(RTL) $(TESTBENCHES)
	$(IVERILOG) $(FLAGS) -s regfile_tb -o $(DEST)/regfile_test $(RTL) verification/tests/regfile_tb.sv
	$(VVP) $(DEST)/regfile_test

cpu: $(RTL) $(TESTBENCHES)
	$(IVERILOG) $(FLAGS) -s cpu_tb -o $(DEST)/cpu_test $(RTL) verification/tests/cpu_tb.sv
	$(VVP) $(DEST)/cpu_test

lint:
	$(VERILATOR) $(LINT_FLAGS) --top-module alu $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module regfile $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module memory $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module adder $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module shift12 $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module decoder $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module we_reg $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module cpu $(RTL)

.PHONY: all lint $(TESTS)

include $(shell cocotb-config --makefiles)/Makefile.sim