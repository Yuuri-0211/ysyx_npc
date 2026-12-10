module branch_decoder(
	input       is_branch,
	input       alu_result,
	input [2:0] fun3,
	output reg  branch_taken
);
	always@(*)begin
		branch_taken = 1'b0;
		if(is_branch)begin
				case(fun3)
					3'b000:branch_taken =  alu_result;//beq
					3'b001:branch_taken = ~alu_result;//ben
					3'b100:branch_taken =  alu_result;//blt
					3'b101:branch_taken = ~alu_result;//bge
					3'b110:branch_taken =  alu_result;//bltu
					3'b111:branch_taken = ~alu_result;//bgeu
					default:branch_taken = 1'b0;
				endcase
			end
	end
endmodule

