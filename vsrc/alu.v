module alu #(parameter W=32)(
	input  [W-1:0] a,
	input  [W-1:0] b,
	input  [3:0] mode,
	output [W-1:0] out,
	output         overflow,
	output				 zero,
	output         carry
	);
//add
	wire [W-1:0] add_sum;
	wire add_overflow,add_zero,add_carry;
	add #(.W(W)) u_add(
										.a(a),
										.b(b),
										.cin(1'b0),
										.sum(add_sum),
										.overflow(add_overflow),
										.zero(add_zero),
										.out_carry(add_carry)
										);
	wire [W+2:0] add_package = {add_sum,add_overflow,add_zero,add_carry};
//add
//sub
	wire [W-1:0] sub_sum;//if a>=b carry=1 else carry = 0
	wire sub_overflow,sub_zero,sub_carry;
	add #(.W(W)) u_sub(
										.a(a),
										.b(~b),
										.cin(1'b1),
										.sum(sub_sum),
										.overflow(sub_overflow),
										.zero(sub_zero),
										.out_carry(sub_carry)
										);
	wire [W+2:0] sub_package = {sub_sum,sub_overflow,sub_zero,sub_carry};
//sub
//not
	wire [W-1:0] not_A = ~a;
	wire [W+2:0] not_package = {not_A,1'b0,not_A==0,1'b0}; 
//not
//and
	wire [W-1:0] and_a_b = a&b;
	wire [W+2:0] and_package = {and_a_b,1'b0,and_a_b==0,1'b0};
//and
//or
	wire [W-1:0] or_a_b = a|b;
	wire [W+2:0] or_package = {or_a_b,1'b0,or_a_b==0,1'b0};
//or
//xor
	wire [W-1:0] xor_a_b = a^b;
	wire [W+2:0] xor_package = {xor_a_b,1'b0,xor_a_b==0,1'b0};
//xor
//a less than b(signed)
	wire signed_less_than = (a[W-1] & ~b[W-1])|(~(a[W-1]^b[W-1]) & sub_sum[W-1]);//要么a为负，b为正，要么ab同号但减法结果为负
	wire [W+2:0]lt_package = {{(W-1){1'b0}},signed_less_than,1'b0,~signed_less_than,1'b0};
//a less than b
//a equal b
	wire [W+2:0]equal_package = {{(W-1){1'b0}},sub_zero,1'b0,~sub_zero,1'b0};
//a equal b
//a less than b(unsigned)
	wire unsigned_less_than = ~sub_carry;
	wire [W+2:0]ltu_package = {{(W-1){1'b0}},unsigned_less_than,1'b0,~unsigned_less_than,1'b0};//1000
//a less than b(unsigned)
//a sll b a逻辑左移b位，低位补零
	wire [W-1:0]sll_result = a << b[4:0];
	wire [W+2:0]sll_package = {sll_result,1'b0,(sll_result==0),1'b0};//1001
//a sll b a逻辑左移b位，低位补零
//a srl b a sra b a逻辑右移，高位补零，a算数右移动，高位补a[31]
	wire is_sra = (mode==4'b1011);
	wire [W-1:0] srl_sra_result;
	wire [W+2:0] srl_package;//1010
	wire [W+2:0] sra_package;//1011
	shift_right u_shift_right(
	.data(a),
	.fill(is_sra?a[31]:1'b0),
	.shift(b[4:0]),
	.result(srl_sra_result)
	);
	assign srl_package = {srl_sra_result,1'b0,(~|srl_sra_result),1'b0};
	assign sra_package = {srl_sra_result,1'b0,(~|srl_sra_result),1'b0};
//a srl b a sra b a逻辑右移，高位补零，a算数右移动，高位补a[31]
//mux
	wire [W+2:0] mux_out;
	MuxKey #(.NR_KEY(12),
		.KEY_LEN(4),
		.DATA_LEN(W+3)
		) u_mux(
						.out(mux_out),
						.key(mode),
						.lut({
									4'b0000,add_package,
									4'b0001,sub_package,
									4'b0010,not_package,
									4'b0011,and_package,
									4'b0100,or_package,
									4'b0101,xor_package,
									4'b0110,lt_package,
									4'b0111,equal_package,
									4'b1000,ltu_package,
									4'b1001,sll_package,
									4'b1010,srl_package,
									4'b1011,sra_package
									})
						)	;
	assign out = mux_out[W+2:3];
	assign overflow = mux_out[2];
	assign zero = mux_out[1];
	assign carry = mux_out[0];
//mux

endmodule

module add #(parameter W=4)(
	input  [W-1:0]  a,
	input  [W-1:0]  b,
	input         cin,
	output [W-1:0]sum,
	output   overflow,
	output       zero,
	output  out_carry
);
	wire [W:0]result={1'b0,a}+{1'b0,b}+{{(W){1'b0}},cin};
	assign sum = result[W-1:0];
	assign out_carry=result[W];
	assign overflow = (a[W-1]==b[W-1])&&(sum[W-1]!=a[W-1]);
	assign zero = !(|sum);
endmodule

module shift_right(
	input [31:0]data,
	input fill,//0是usigned 1是signed
	input [4:0]shift,//32位alu只需要移动5位，移动33和移动1是一个意思，所以高位全不要就完事了
	output [31:0]result
);
	wire [31:0]stage0 = shift[0] ? {fill,data[31:1]} : data;
	wire [31:0]stage1 = shift[1] ? {{2{fill}},stage0[31:2]} : stage0;
	wire [31:0]stage2 = shift[2] ? {{4{fill}},stage1[31:4]} : stage1;
	wire [31:0]stage3 = shift[3] ? {{8{fill}},stage2[31:8]} : stage2;
	wire [31:0]stage4 = shift[4] ? {{16{fill}},stage3[31:16]} : stage3;
	
	assign result = stage4;

endmodule

