module alu_decoder(
	input  [2:0] fun3,
	input  [1:0] alu_op,//10=i,01=r,00=地址类指令比如lw lh lb lbu jalr这些需要rs1+imm的指令，他们也有fun3,但alu只需要加法
	//alu_op 11=branch指令
	input  [6:0] fun7,
	output reg [3:0] alu_mode
);
	always@(*)begin
		alu_mode = 4'b0;
		case(alu_op)
			2'b00:alu_mode = 4'b0000;//add rs1+imm
			2'b10:begin
				case(fun3)
					3'b000:alu_mode = 4'b0000;//addi
					3'b100:alu_mode = 4'b0101;//xori
					3'b010:alu_mode = 4'b0110;//a less than b slti
					3'b011:alu_mode = 4'b1000;//sltu
					3'b110:alu_mode = 4'b0100;//ori
					3'b111:alu_mode = 4'b0011;//andi
					3'b001:alu_mode = 4'b1001;//slli逻辑左移动
					3'b101:begin
						if(fun7==7'b0100000)
							alu_mode = 4'b1011;//srai//算数右移动
						else
							alu_mode = 4'b1010;//srli
					end
					default:alu_mode = 4'b0000;//有部分空缺，空着的就先默认是加法吧
				endcase
			end
			2'b01:begin
				case(fun3)
					3'b000:begin
						if(fun7==7'b0100000)
							alu_mode = 4'b0001;//sub
						else
							alu_mode = 4'b0000;//add
					end
					3'b010:alu_mode = 4'b0110;//slt
					3'b100:alu_mode = 4'b0101;//xor
					3'b110:alu_mode = 4'b0100;//or
					3'b111:alu_mode = 4'b0011;//and
					3'b011:alu_mode = 4'b1000;//sltu
					3'b001:alu_mode = 4'b1001;//sll
					3'b101:begin
						if(fun7==7'b0100000)
							alu_mode = 4'b1011;//sra
						else
							alu_mode = 4'b1010;//srl
					end
					default:alu_mode = 4'b0000;//依然是有部分空缺，空着的先默认加法
				endcase
			end
			2'b11:begin
				case(fun3)
					3'b000,3'b001:alu_mode = 4'b0111;//beq bne用equal
					3'b100,3'b101:alu_mode = 4'b0110;//blt bge用lt
					3'b110,3'b111:alu_mode = 4'b1000;//bltu bgeu用ltu
					default:alu_mode = 4'b0111;
				endcase
			end
			default:alu_mode = 4'b0000;//依然是默认加法吧
		endcase
	end
endmodule

