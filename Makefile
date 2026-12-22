all:
	iverilog -g2012 -o alu_test rtl/types.sv rtl/alu.sv verification/alu_tb.sv
	vvp alu_test