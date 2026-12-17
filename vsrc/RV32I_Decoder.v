module RV32I_Decoder(
    input  wire [31:0] inst,
    
    output reg         reg_write,   // 写寄存器使能
    output reg         mem_read,    // 读内存使能 (lw, lbu)
    output reg         mem_write,   // 写内存使能 (sw, sb)
    output reg  [1:0]  result_src,  // 写回数据选择 (00:ALU, 01:Mem, 10:PC+4, 11:imm_u)
    output reg         alu_src,     // ALU的B口选择 (0:rs2, 1:imm)
    output reg  [1:0]  alu_op,      // ALU粗粒度操作 (00:算地址, 01:R型, 10:I型，11:B型)
    output reg  [1:0]  pc_src,      // PC来源 (0:PC+4, 01:alu_result/jalr，10:alu_result/branch)
    output reg  [2:0]  imm_sel,     // 立即数类型 (000:I, 001:S, 010:B, 011:U, 100:J)
    output reg         is_ebreak,   // 停机信号
    output reg         is_jalr,     //pc_load用
    output reg         is_branch,   //pc_load用
    output reg         is_jal,
    output reg         is_auipc     //auipic
);

    // 指令字段提取
    wire [6:0] opcode = inst[6:0];
    wire [2:0] funct3 = inst[14:12];
    wire [6:0] funct7 = inst[31:25];
    wire [11:0] imm_i = inst[31:20];

    always @(*) begin
        reg_write  = 1'b0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00; // 默认选 ALU 结果
        alu_src    = 1'b0;  // 默认选 rs2
        alu_op     = 2'b00; // 默认做加法
        pc_src     = 2'b00;  // 默认 PC+4
        imm_sel    = 3'b000;// 默认 I 型
        is_ebreak  = 1'b0;
        is_jalr    = 1'b0;
        is_branch  = 1'b0;
        is_jal     = 1'b0;
        is_auipc   = 1'b0;

        case (opcode)
            7'h13: begin // I 型算术指令 (addi, slti...)
                reg_write = 1'b1;
                alu_src   = 1'b1;  // 第二操作数是立即数
                alu_op    = 2'b10; // 告诉 ALU Decoder 这是 I 型
                imm_sel   = 3'b000;// I 型立即数
            end
            
            7'h17:begin //auipc
            	reg_write  = 1'b1;
            	is_auipc   = 1'b1;
            	result_src = 2'b00;
            	alu_src    = 1'b1;
            	alu_op     = 2'b00;
            	imm_sel    = 3'b011; 
            end
            
            7'h33: begin // R 型算术指令 (add, sub...)
                reg_write = 1'b1;
                alu_src   = 1'b0;  // 第二操作数是 rs2
                alu_op    = 2'b01; // 告诉 ALU Decoder 这是 R 型
            end
            
            7'h03: begin // Load 指令 (lw, lbu)
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                alu_src    = 1'b1;
                alu_op     = 2'b00; // 算地址 (加法)
                result_src = 2'b01; // 写回数据来自内存
                imm_sel    = 3'b000;// I 型立即数
            end
            
            7'h23: begin // Store 指令 (sw, sb)
                mem_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b00; // 算地址 (加法)
                imm_sel   = 3'b001;// S 型立即数
            end
            
            7'h37: begin // LUI 指令
                reg_write  = 1'b1;
                result_src = 2'b11; // 写回数据直接来自立即数生成器 (imm_u)
                imm_sel    = 3'b011;// U 型立即数
            end
            
            7'h63:begin //Branch指令
            	is_branch  = 1'b1;
            	alu_op     = 2'b11;//b型
            	alu_src    = 1'b0;//rs1和rs2进行运算
            	pc_src     = 2'b10;//下一条pc来在ALU 结果但是和jalr的不一样 这个是rs1与rs2
            	imm_sel    = 3'b010;//B型
            end
            
            7'h67: begin // JALR 指令
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                alu_op     = 2'b00; // 算跳转地址 (rs1 + imm)
                result_src = 2'b10; // 写回数据来自 PC+4
                pc_src     = 2'b01;  // 下一条 PC 来自 ALU 结果，rs1与imm_i
                imm_sel    = 3'b000;// I 型立即数
                is_jalr    = 1'b1;  //pc jump!
            end
            
            7'h6F:begin
            	reg_write  = 1'b1;
            	imm_sel    = 3'b100;
            	is_jal     = 1'b1;
            	result_src = 2'b10;
            	pc_src     = 2'b10;
            end
            
            7'h73: begin // SYSTEM 指令 (ebreak)
                if (funct3 == 3'h0 && imm_i == 12'h001) begin
                    is_ebreak = 1'b1;
                end
            end
            
            default: begin
                // 遇到未知指令，可以在这里报错，或者什么都不做
            end
        endcase
    end

endmodule

