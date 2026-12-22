all:
	iverilog -g2012 -o alu_test rtl/types.sv rtl/alu.sv rtl/regfile.sv verification/alu_tb.sv
	iverilog -g2012 -o regfile_test rtl/types.sv rtl/alu.sv rtl/regfile.sv verification/regfile_tb.sv
	vvp alu_test
	vvp regfile_test