module reg_files#(parameter AD_W=5,
						parameter DA_W=32)(
						input wire clk,
						//同步写入
						input wire						 rf_en,
						input wire  [DA_W-1:0] wdata_in,
						input wire  [AD_W-1:0] waddr,

						//异步读取
						input wire  [AD_W-1:0]raddr1,
						output  [DA_W-1:0]rdata1_out,
						input wire  [AD_W-1:0]raddr2,
						output  [DA_W-1:0]rdata2_out,
						
						//监视部分
						input wire  [AD_W-1:0]monitor_reg_addr,
						output  [DA_W-1:0]monitor_reg_data
						);
	reg [DA_W-1:0]reg_files_mem[0:(1<<AD_W)-1];
	always @(posedge clk)begin
		if(rf_en&(waddr!=5'b0)) begin
			reg_files_mem[waddr] <= wdata_in;
		end
	end

	assign rdata1_out = (raddr1==5'b0) ? {DA_W{1'b0}} : reg_files_mem[raddr1];
	assign rdata2_out = (raddr2==5'b0) ? {DA_W{1'b0}} : reg_files_mem[raddr2];
	assign monitor_reg_data = (monitor_reg_addr==5'b0) ? {DA_W{1'b0}} : reg_files_mem[monitor_reg_addr];

endmodule

