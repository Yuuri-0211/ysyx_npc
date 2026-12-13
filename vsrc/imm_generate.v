module imm_generate(
	input [31:0]inst,
	input [2 :0]imm_type,
	output reg [31:0]imm 
);
	always@(*)begin
		imm = 32'b0;
		case(imm_type)
			3'b000: imm = {{20{inst[31]}},inst[31:20]};//imm_i
			3'b001: imm = {{20{inst[31]}},inst[31:25],inst[11:7]};//imm_s store
			3'b010: imm = {{19{inst[31]}},inst[31],inst[7],inst[30:25],inst[11:8],1'b0};//imm_b branch
			3'b011: imm = {inst[31:12],12'b0};//imm_u lui
			3'b100: imm = {{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};//imm_j
			default : imm = 32'b0;
		endcase
	end
endmodule

