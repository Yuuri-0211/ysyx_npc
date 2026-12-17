module RV32I(
	input clk,rst,hand_rst,
	input [7:0]reg_dm_addr,//低4位给regfile
	input reg_dm_switch,//0给dm，1给reg
	output [7:0]seg0_h,
	output [7:0]seg0_l,
	output [7:0]seg1_h,
	output [7:0]seg1_l,
	output [7:0]seg2_h,
	output [7:0]seg2_l,
	output [7:0]seg3_h,
	output [7:0]seg3_l,
	output [7:0]pc_data
);

//慢点
//reg [31:0]count;
//reg clk_count_1s;
//	always@(posedge clk) begin
//		if(rst) begin
//			count <= 0;
//			clk_count_1s <= 0;
//		end else begin
//			if(count>=5_000_000) begin
//				count <= 0;
//				clk_count_1s <= 1;
//			end else begin
//				count <= count + 1;
//				clk_count_1s <= 0;
//			end
//		end
//	end
//慢点

	wire [31:0]pc_next;//给jalr的rd用的
	wire [31:0]pc_out;
	wire [31:0]pc_write_data;
	wire [31:0]branch_jal_target = pc_out + imm;//这俩居然是一个表达式，合并成一个吧
//	wire [31:0]jal_target = pc_out + imm;
	wire branch_taken;
	wire pc_load_final = is_jal | is_jalr | (is_branch & branch_taken);
	
	PC #(.W(32)) u_PC(
		.clk(clk),
		.rst(rst|hand_rst),
		.pc_load(pc_load_final),
		.write_data(pc_write_data),
		.pc_stop(is_ebreak),
		.out(pc_out),
		.pc_4(pc_next)
		);
	wire [31:0]pc_out_w = pc_out>>2;//rom专用
	assign pc_data = pc_out_w[7:0];//led专用,字索引
	
	branch_decoder u_branch_decoder(
		.is_branch(is_branch),
		.fun3(fun3),
		.alu_result(alu_result[0]),
		.branch_taken(branch_taken)
	);
	
	MuxKey #(
		.NR_KEY(3),
		.KEY_LEN(2),
		.DATA_LEN(32)
	) u_pc_write_data_mux(
		.out(pc_write_data),
		.key(pc_src),
		.lut({
			2'b00,32'b0,//不跳转，所以全0吧，反正也写不进去
			2'b01,(alu_result & 32'hFFFFFFFC),
			2'b10,branch_jal_target//jal和branch都是pc_out + imm干脆省一行算了
//			2'b11,jal_target//j指令，留着后面来
			})
	);
//
	wire [31:0]inst;
	wire [31:0]imm;
	rom #(.AD_W(8),
				.DA_W(32))u_rom(
				.addr_in(pc_out_w[7:0]),
				.data_out(inst)
				);
	imm_generate u_imm_generate(
		.inst(inst),
		.imm_type(imm_type),
		.imm(imm)
	);
	wire [4:0] rs2   = inst[24:20];
	wire [4:0] rs1   = inst[19:15];
	wire [2:0] fun3  = inst[14:12];
	wire [6:0] fun7  = inst[31:25];
	wire [4:0] rd    = inst[11:7];
	wire [6:0] opcode= inst[6:0];
//
	wire reg_write,dm_write,dm_read,alu_b,is_ebreak,is_jalr,is_branch,is_jal,is_auipc;
	wire [1:0]pc_src;
	wire [1:0]reg_files_writemode;
	wire [1:0]alu_op;
	wire [2:0]imm_type;
	RV32I_Decoder u_rv32i_decoder(
		.inst(inst),
		.reg_write(reg_write),
		.mem_write(dm_write),
		.mem_read(dm_read),
		.result_src(reg_files_writemode),
		.alu_src(alu_b),
		.alu_op(alu_op),
		.pc_src(pc_src),
		.imm_sel(imm_type),
		.is_ebreak(is_ebreak),
		.is_jalr(is_jalr),
		.is_branch(is_branch),
		.is_jal(is_jal),
		.is_auipc(is_auipc)
	);
//
	wire [4 :0]monitor_reg_addr = reg_dm_addr[4:0];
	wire [31:0]monitor_reg_data;
	wire [31:0]rs2_data;
	wire [31:0]rs1_data;
	reg_files #(.AD_W(5),
							.DA_W(32))u_reg_files(
							.clk(clk),
							.rf_en(reg_write),//write_data_enable
							.wdata_in(reg_files_datain),
							.waddr(rd),
							.raddr1(rs1),
							.rdata1_out(rs1_data),
							.raddr2(rs2),
							.rdata2_out(rs2_data),
							.monitor_reg_addr(monitor_reg_addr),
							.monitor_reg_data(monitor_reg_data)
							);
	wire [31:0]reg_files_datain;
	wire [31:0]alu_result;
	wire [31:0]load_result;
	wire [31:0]jalr_result= pc_next;
	wire [31:0]lui_result = imm;
	MuxKey #(
	.NR_KEY(4),
	.KEY_LEN(2),
	.DATA_LEN(32)
	) u_mux_reg_files_datain(
	.out(reg_files_datain),
	.key(reg_files_writemode),
	.lut({
			2'b00,alu_result,
			2'b01,load_result,
			2'b10,jalr_result,
			2'b11,lui_result
		})
	);
//
	wire [7 :0]monitor_dm_addr = reg_dm_addr;
	wire [31:0]monitor_dm_data;
	wire [31:0]r_dm_data;
	wire [31:0]store_data;
	wire [3 :0]w_strb;
	DataMemory #(.AD_W(8),
							 .DA_W(32))u_data_memory(
							 .clk(clk),
							 .w_en(dm_write),
							 .r_en(dm_read),
							 .w_addr(alu_result[9:2]),
							 .w_strb(w_strb),
							 .w_data(store_data),
							 .r_addr(alu_result[9:2]),
							 .r_data(r_dm_data),
							 .monitor_dm_addr(monitor_dm_addr),
							 .monitor_dm_data(monitor_dm_data)
							 );
	wire [31:0] reg_dm_data;
	assign reg_dm_data = reg_dm_switch ? monitor_reg_data : monitor_dm_data;
	seg u_seg0(
		.data(reg_dm_data[7:0]),
		.high(seg0_h),
		.low(seg0_l)
	);
	seg u_seg1(
		.data(reg_dm_data[15:8]),
		.high(seg1_h),
		.low(seg1_l)
	);
	seg u_seg2(
		.data(reg_dm_data[23:16]),
		.high(seg2_h),
		.low(seg2_l)
	);
	seg u_seg3(
		.data(reg_dm_data[31:24]),
		.high(seg3_h),
		.low(seg3_l)
	);

	loadDataAligner u_load(
		.DM_rdata(r_dm_data),
		.fun3(fun3),
		.addr_byte(alu_result[1:0]),
		.load_data(load_result)
	);

	storeDataAligner u_store(//永远从rs2的最低位字节开始取，没有只取第二个字节的说法
		.rs2_data(rs2_data),
		.fun3(fun3),
		.addr_byte(alu_result[1:0]),
		.store_data(store_data),
		.w_strb(w_strb)
	);
//
	wire[3:0]alu_mode;
	wire[31:0]alu_imm_rs2;
	wire[31:0]alu_auipc_rs1;
	assign alu_auipc_rs1 = is_auipc ? pc_out : rs1_data;
	assign alu_imm_rs2 = alu_b ? imm : rs2_data;
	alu_decoder u_alu_decoder(
		.fun3(fun3),
		.alu_op(alu_op),
		.fun7(fun7),
		.alu_mode(alu_mode)
	);
	
	alu #(.W(32))u_alu(
		.a(alu_auipc_rs1),
		.b(alu_imm_rs2),
		.mode(alu_mode),
		.out(alu_result),
		.overflow(),
		.zero(),
		.carry()
	);
//	
endmodule

