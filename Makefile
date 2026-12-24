IVERILOG = iverilog
VVP = vvp
VERILATOR = verilator

FLAGS = -g2012 -Wall
LINT_FLAGS = --lint-only -Wall --timing

RTL = \
	rtl/types.sv \
	rtl/alu.sv \
	rtl/regfile.sv \
	rtl/memory.sv \
	rtl/adder.sv \
	rtl/shift12.sv

TESTBENCHES = \
	verification/alu_tb.sv \
	verification/regfile_tb.sv

TESTS = alu regfile

all: $(TESTS)

alu: $(RTL) $(TESTBENCHES)
	$(IVERILOG) $(FLAGS) -s alu_tb -o alu_test $(RTL) verification/alu_tb.sv
	$(VVP) alu_test

regfile: $(RTL) $(TESTBENCHES)
	$(IVERILOG) $(FLAGS) -s regfile_tb -o regfile_test $(RTL) verification/regfile_tb.sv
	$(VVP) regfile_test

lint:
	$(VERILATOR) $(LINT_FLAGS) --top-module alu $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module regfile $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module memory $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module adder $(RTL)
	$(VERILATOR) $(LINT_FLAGS) --top-module shift12 $(RTL)

clean:
	rm -f *_test

.PHONY: all clean lint $(TESTS)