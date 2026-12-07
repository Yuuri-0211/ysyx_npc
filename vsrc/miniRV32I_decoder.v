module riscv_decoder (
    input  wire [31:0] inst,        // 32位指令
    output wire        is_r_type,   // 是否是 R 型指令 (opcode == 0x33)
    output wire        is_addi,     // 是否是 addi 指令 (opcode == 0x13 && funct3 == 0)
    output wire        is_lw,       // 是否是 lw 指令 (opcode == 0x03 && funct3 == 2)
    output wire        is_sw        // 是否是 sw 指令 (opcode == 0x23 && funct3 == 2)
);

    // 提取字段
    wire [6:0] opcode = inst[6:0];
    wire [2:0] funct3 = inst[14:12];

    // 1. 判断 opcode 是否为 0x33 (R型)
    param_comp #(
        .WIDTH(7), .CMP_VALUE(7'h33)
    ) cmp_op_33 (
        .din(opcode), .match(is_r_type)
    );

    // 2. 判断 opcode 是否为 0x13 (I型)
    wire is_op_13;
    param_comp #(
        .WIDTH(7), .CMP_VALUE(7'h13)
    ) cmp_op_13 (
        .din(opcode), .match(is_op_13)
    );

    // 3. 判断 opcode 是否为 0x03 (Load)
    wire is_op_03;
    param_comp #(
        .WIDTH(7), .CMP_VALUE(7'h03)
    ) cmp_op_03 (
        .din(opcode), .match(is_op_03)
    );

    // 4. 判断 opcode 是否为 0x23 (Store)
    wire is_op_23;
    param_comp #(
        .WIDTH(7), .CMP_VALUE(7'h23)
    ) cmp_op_23 (
        .din(opcode), .match(is_op_23)
    );

    // 5. 判断 funct3 是否为 0 (addi)
    wire is_f3_0;
    param_comp #(
        .WIDTH(3), .CMP_VALUE(3'd0)
    ) cmp_f3_0 (
        .din(funct3), .match(is_f3_0)
    );

    // 6. 判断 funct3 是否为 2 (lw / sw)
    wire is_f3_2;
    param_comp #(
        .WIDTH(3), .CMP_VALUE(3'd2)
    ) cmp_f3_2 (
        .din(funct3), .match(is_f3_2)
    );

    // 7. 组合出最终指令信号
    assign is_addi = is_op_13 & is_f3_0;   // opcode == 0x13 且 funct3 == 0
    assign is_lw   = is_op_03 & is_f3_2;   // opcode == 0x03 且 funct3 == 2
    assign is_sw   = is_op_23 & is_f3_2;   // opcode == 0x23 且 funct3 == 2

endmodule

module param_comp #(
    parameter WIDTH     = 7,            // 比较的位宽，比如 opcode 是 7 位，funct3 是 3 位
    parameter CMP_VALUE = 7'h33,        // 要比较的目标常数，比如 0x33 (R型指令)
    parameter IS_NOT    = 0             // 0: 输出相等 (==) 的结果；1: 输出不相等 (!=) 的结果
)(
    input wire [WIDTH-1:0] din,         // 输入的待比较信号（比如 opcode）
    output wire            match        // 比较结果：1 表示匹配，0 表示不匹配
);

    // 核心逻辑：直接把输入和参数进行比较
    // 如果 IS_NOT == 0，输出 din == CMP_VALUE
    // 如果 IS_NOT == 1，输出 din != CMP_VALUE
    assign match = (IS_NOT == 0) ? (din == CMP_VALUE) : (din != CMP_VALUE);

endmodule


