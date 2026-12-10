module storeDataAligner(
	input [31:0] rs2_data,
	input [2:0]  fun3,
	input [1:0]  addr_byte,
	output reg [31:0] store_data,
	output reg [3:0]  w_strb
);
	wire [7:0]  byte0 = rs2_data[7:0];
//	wire [7:0] byte1 = rs2_data[15:8];
//	wire [7:0]byte2 = rs2_data[23:16];
//	wire [7:0]byte3 = rs2_data[31:24];
	wire [15:0] half0 = rs2_data[15:0];
//	wire [15:0]half1 = rs2_data[31:16];

	always@(*)begin
		store_data = 32'b0;
		w_strb = 4'b0;
		case(fun3)
			3'b000:begin//sb只取rs2的最低一个字节
				case(addr_byte)
					2'b00:begin store_data = {24'b0,byte0};      w_strb = 4'b0001; end
					2'b01:begin store_data = {16'b0,byte0,8'b0}; w_strb = 4'b0010; end
					2'b10:begin store_data = {8'b0,byte0,16'b0}; w_strb = 4'b0100; end
					2'b11:begin store_data = {byte0,24'b0};      w_strb = 4'b1000; end
				endcase
			end
			3'b001:begin//sh只取rs2的最低两个字节
				case(addr_byte[1])
					1'b0:begin store_data = {16'b0,half0}; w_strb = 4'b0011; end
					1'b1:begin store_data = {half0,16'b0}; w_strb = 4'b1100; end
				endcase
			end
			3'b010:begin//sw
				store_data = rs2_data; w_strb = 4'b1111;
			end
			default:begin
				store_data = 32'b0; w_strb = 4'b0;
			end
		endcase	
	end
endmodule

