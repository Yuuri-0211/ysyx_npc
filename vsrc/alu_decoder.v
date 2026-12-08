module alu_decoder(
	input  [2:0] fun3,
	input  [1:0] alu_op,//01=i,10=r,00=地址类指令比如lw lh lb lbu jalr这些需要rs1+imm的指令，他们也有fun3,但alu只需要加法
	input  [6:0] fun7,
	output reg [2:0] alu_mode
);
	always@(*)begin
		case(alu_op)
			2'b00:alu_mode = 3'b000;//add rs1+imm
			2'b10:begin
				case(fun3)
					3'b000:alu_mode = 3'b000;//addi
					3'b100:alu_mode = 3'b101;//xori
					3'b010:alu_mode = 3'b110;//a less than b slti
					3'b110:alu_mode = 3'b100;//ori
					3'b111:alu_mode = 3'b011;//andi
					default:alu_mode = 3'b000;//有部分空缺，空着的就先默认是加法吧
				endcase
			end
			2'b01:begin
				case(fun3)
					3'b000:begin
						if(fun7==7'b0100000)
							alu_mode = 3'b001;//sub
						else
							alu_mode = 3'b000;//add
					end
					3'b010:alu_mode = 3'b110;//slt
					3'b100:alu_mode = 3'b101;//xor
					3'b110:alu_mode = 3'b100;//or
					3'b111:alu_mode = 3'b011;//and
					default:alu_mode = 3'b000;//依然是有部分空缺，空着的先默认加法
				endcase
			end
			default:alu_mode = 3'b000;//依然是默认加法吧
		endcase
	end
endmodule

