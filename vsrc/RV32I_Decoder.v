module RV32I_Decoder(
	input [31:0] inst;
	output is_addi,is_jalr,is_add,is_sub,is_lui,is_s,is_l
);
	wire opcode = inst[6:0];
	wire fun3 = inst[14:2];
	wire fun7 = inst[31:25];

	wire op_03;
	compare #(.width(7),
						.value(7'h03),
						.cmp_mode(0)
						)u_op03(
						.din(opcode),
						.match(op_03)
						);
	wire op_13;
	compare #(.width(7),
						.value(7'h13),
						.cmp_mode(0)
						)u_op13(
						.din(opcode),
						.match(op_13)
						);
	wire op_23;
	compare #(.width(7),
						.value(7'h23),
						.cmp_mode(0)
						)u_op23(
						.din(opcode),
						.match(op_23)
						);
	wire op_33;
	compare #(.width(7),
						.value(7'h33),
						.cmp_mode(0)
						)u_op33(
						.din(opcode),
						.match(op_33)
						);
	wire op_37;
	compare #(.width(7),
						.value(7'h37),
						.cmp_mode(0)
						)u_op37(
						.din(opcode),
						.match(op_37)
						);
	wire op_67;
	compare #(.width(7),
						.value(7'h67),
						.cmp_mode(0)
						)u_op67(
						.din(opcode),
						.match(op_67)
						);
/*	wire op_73;
	compare #(.width(7),
						.value(7'h73),
						.cmp_mode(0)
						)u_op73(
						.din(opcode),
						.match(op_73)
						);
*/
	wire fun7_0;
	compare #(.width(7),
						.value(7'h00),
						.cmp_mode(0)
						)u_fun7_0(
						.din(fun7),
						.match(fun7_0)
						);
	wire fun7_20;
	compare #(.width(7),
						.value(7'h20),
						.cmp_mode(0)
						)u_fun7_20(
						.din(fun7),
						.match(fun7_20)
						);

	assign is_l    = op_03;
	assign is_addi = op_13 & fun3_0;
	assign is_s    = op_23;
	//assign is_add  = op_33 & fun3_0 & fun7_0;
	//assign is_sub  = op_33 & fun3_0 & fun7_20;
	assign is_lui  = op_37;
	assign is_jalr = op_67;

endmodule

module compare#(
	parameter width=7,
	parameter value=7'h33,
	parameter cmp_mode=0 //cmp_mode=0,相等输出1,cmp_mode=1,不相等输出1
)(
	input [width-1:0] din,
	output match
);
	assign match = (cmp_mode==0)?(din==value):(din!=value);
endmodule
