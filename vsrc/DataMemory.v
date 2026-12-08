module DataMemory #(
	parameter AD_W = 8,
	parameter DA_W = 32
) (
	input clk,w_en,
	input [AD_W-1:0]w_addr,//write
	input [AD_W-1:0]r_addr,
	input [DA_W-1:0]w_data,
	input [AD_W-1:0]monitor_dm_addr,
	input [3:0]w_strb,//掩码用来一个字节一个字节修改用的，或者两个字节两个字节修改，毕竟有半字和字节指令
	input r_en,
	output [DA_W-1:0]r_data,
	output [DA_W-1:0]monitor_dm_data
);
	reg [DA_W-1:0]ram_mem[0:(1<<AD_W)-1];
	
	always@(posedge clk)begin
		if(w_en)begin
			if(w_strb[0]) ram_mem[w_addr][7:0]   <= w_data[7:0];
			if(w_strb[1]) ram_mem[w_addr][15:8]  <= w_data[15:8];
			if(w_strb[2]) ram_mem[w_addr][23:16] <= w_data[23:16];
			if(w_strb[3]) ram_mem[w_addr][31:24] <= w_data[31:24]; 
			end
	end

	assign r_data = r_en ? ram_mem[r_addr] : 32'b0;
	assign monitor_dm_data = ram_mem[monitor_dm_addr];
endmodule

