IVERILOG = iverilog
VVP = vvp
FLAGS = -g2012

RTL = \
	rtl/types.sv \
	rtl/alu.sv \
	rtl/regfile.sv \
	rtl/control.sv \
	rtl/cpu.sv \
	rtl/memory.sv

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

clean:
	rm -f *_test