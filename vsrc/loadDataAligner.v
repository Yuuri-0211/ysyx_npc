module loadDataAligner(
	input [31:0]DM_rdata,
	input [2:0] fun3,
	input [1:0] addr_byte,
	output reg [31:0]load_data
);
	wire [7:0]  byte0 = DM_rdata[7:0];
	wire [7:0] byte1 = DM_rdata[15:8];
	wire [7:0]byte2 = DM_rdata[23:16];
	wire [7:0]byte3 = DM_rdata[31:24];
	wire [15:0] half0 = DM_rdata[15:0];
	wire [15:0]half1 = DM_rdata[31:16];

always@(*)begin
	load_data = 32'b0;
	case(fun3)
		3'b000:begin//lb
					case(addr_byte)
						2'b00:load_data = {{24{byte0[7]}},byte0};
						2'b01:load_data = {{24{byte1[7]}},byte1};
						2'b10:load_data = {{24{byte2[7]}},byte2};
						2'b11:load_data = {{24{byte3[7]}},byte3};
					endcase
				end
		3'b001:begin//lh
					case(addr_byte[1])
						1'b0:load_data = {{16{half0[15]}},half0};
						1'b1:load_data = {{16{half1[15]}},half1};
					endcase	
				end
		3'b010:load_data = DM_rdata;//lw
		3'b100:begin//lbu
					case(addr_byte)
						2'b00:load_data = {{24{1'b0}},byte0};
						2'b01:load_data = {{24{1'b0}},byte1};
						2'b10:load_data = {{24{1'b0}},byte2};
						2'b11:load_data = {{24{1'b0}},byte3};
					endcase
				end
		3'b101:begin//lhu
					case(addr_byte[1])
						1'b0:load_data = {{16{1'b0}},half0};
						1'b1:load_data = {{16{1'b0}},half1};
					endcase
				end
		default:load_data = 32'b0;
	endcase
end
endmodule


