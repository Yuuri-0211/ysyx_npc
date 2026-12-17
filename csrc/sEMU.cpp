#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>

int is_ebreak = 0;
uint32_t PC = 0;
uint32_t R[32]={0};
uint8_t  DM[1024]={0};
uint8_t IM[1024]={0};//这次不手动输入了直接load函数
void ref_load_rom(const char* filename){
	FILE *fp = fopen(filename, "r");
    if (fp == NULL) {
        printf("错误: 找不到文件 %s\n", filename);
        exit(1);
    }
    
    char line[32];
    int i = 0;
    // 按行读取十六进制字符串
    while (fscanf(fp, "%s", line) != EOF) {
        uint32_t inst;
        // 把字符串（如 "00100093"）解析成 32 位整数
        sscanf(line, "%x", &inst);
        
        // 手动拆解小端序放入 IM 数组
        IM[i * 4 + 0] = inst & 0xFF;         // 低字节放低地址
        IM[i * 4 + 1] = (inst >> 8) & 0xFF;
        IM[i * 4 + 2] = (inst >> 16) & 0xFF;
        IM[i * 4 + 3] = (inst >> 24) & 0xFF; // 高字节放高地址
        i++;
    }
    fclose(fp);
    printf("成功加载了 %d 条指令\n", i);
};
void write_reg(uint8_t rd,uint32_t value){
	if(rd!=0){
		R[rd] = value;
		}
	};
void ref_inst_cycle(){
	//取址
	if((PC & 0x3) !=0){//这里提前检查PC是不是4的倍数
		printf("Fatal: Instruction 地址没对齐! PC = 0x%08X\n",PC);
		exit(1);
		}
	uint32_t inst = IM[PC] | (IM[PC+1]<<8) | (IM[PC+2]<<16) | (IM[PC+3]<<24);
	//译码
	uint32_t opcode = inst & 0x0000007F;
		//i指令
	uint32_t rd = (inst>>7) & 0x0000001F;
	uint32_t function3 = (inst>>12) & 0x00000007;
	uint32_t function7 = (inst>>25)&0x7F;
	uint32_t rs1 = (inst>>15) & 0x0000001F;
	uint32_t rs2 = (inst>>20) & 0x0000001F;
	int32_t imm = (int32_t)inst >> 20;//这里直接转换成带符号的int32_t然后右移就行了，本来左边也没东西了，也不用&0x00000FFF了,先转化再移动
	int32_t imm_s = ((int32_t)inst>>25<<5) | ((inst>>7) & 0x1F);
	uint32_t imm_u = inst & 0xFFFFF000;//lui里是把imm的20位放在rd寄存器的高20位，低置0，而且也没有符号位
	uint32_t imm_b_raw = 0;
	imm_b_raw |= ((inst>>31) & 1)<<12;//imm_b 12bit
	imm_b_raw |= ((inst>> 7) & 1)<<11;//imm_b 11bit
	imm_b_raw |= ((inst>>25) & 0x3F)<<5;//imm_b [10:5]
	imm_b_raw |= ((inst>> 8) & 0xF)<<1;//imm_b[4:1] imm_b[0]=0
	int32_t imm_b;
	if(imm_b_raw&(1<<12)){
		imm_b = (int32_t)(imm_b_raw | 0xFFFFE000);
		}else{
			imm_b = (int32_t)imm_b_raw;
		}
	int32_t imm_j = ((inst & 0x80000000) >> 11) | // inst[31] -> imm[20]
                (inst & 0x000FF000) |         // inst[19:12] -> imm[19:12]
                ((inst & 0x00100000) >> 9) |  // inst[20] -> imm[11]
                ((inst & 0x7FE00000) >> 20);  // inst[30:21] -> imm[10:1]
// 此时算出来的最高位是 imm[20]，由于 C 语言 int32_t 会自动识别最高位为符号位，
// 我们不需要手动补齐低 0（位运算已经对齐了），直接跳转即可。
	//插入一步断点，这一步不属于流水线，是方便查验的
	//执行 
	switch(opcode){
		case 0x03:{
			switch(function3){//i指令
				case 0x0:{//lb
					uint32_t addr = R[rs1] + imm;
					if(addr>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					uint8_t byte = DM[addr];
					int32_t data = (int8_t)byte;
					write_reg(rd,(uint32_t)data);
					PC+=4;
					break;
					}
				case 0x1:{//lh
					uint32_t addr = R[rs1] + imm;
					if((addr&0x1)!=0){
						printf("地址没对齐addr=0x%08x\n",addr);
						exit(1);
						}
					if((addr+1)>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					uint16_t half = DM[addr] | (DM[addr+1]<<8);
					int32_t data = (int16_t)half;
					write_reg(rd,data);
					PC+=4;
					break;
					}
				case 0x2:{//lw,lw rd offset(rs1)把DM[R[rs1]+offset]及后面共4个字节的数据放入rd里
					uint32_t addr = R[rs1] + imm;
					if((addr&0x3)!=0){
						printf("地址没对齐addr=0x%08x\n",addr);
						exit(1);
						}
					if((addr+3)>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					uint32_t data = DM[addr] | (DM[addr+1]<<8) | (DM[addr+2]<<16) | (DM[addr+3]<<24);
					write_reg(rd,data);
					PC += 4;
					break;
					}
				case 0x4:{//lbu lbu rd offset(rs1)把DM[addr]的内容放到rd里，高位置0
					uint32_t addr = R[rs1] + imm;
					if(addr>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					uint32_t data = DM[addr];
					write_reg(rd,data);
					PC += 4;
					break;
					}
				case 0x5:{//lhu
					uint32_t addr = R[rs1] + imm;
					if((addr&0x1)!=0){
						printf("地址没对齐addr=0x%08x\n",addr);
						exit(1);
						}
					if((addr+1)>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					uint16_t half = DM[addr] | (DM[addr+1]<<8);
					uint32_t data = half;
					write_reg(rd,data);
					PC+=4;
					break;
					} 
				}
			break;
			}
		case 0x13:{//001011属于I指令
			switch(function3){//根据function3再分一次指令
				case 0x0:{//addi
					uint32_t result = R[rs1] + imm;
					write_reg(rd,result);
					PC += 4;
					break;
					}
				case 0x1:{//slli
					uint32_t result = R[rs1] << (imm & 0x1F);
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x2:{//slti
					uint32_t result = 0;
					if((int32_t)R[rs1]<imm)
						result = 1;
					else
						result = 0;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x3:{//sltiu
					uint32_t result = 0;
					if(R[rs1]<(uint32_t)imm)
						result = 1;
					else
						result = 0;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x4:{//xori
					uint32_t result = R[rs1] ^ imm;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x5:{
					if(function7==0x00){//srli
						uint32_t result = R[rs1] >> (imm & 0x1F);
						write_reg(rd,result);
						PC+=4;
						break;
						}else if(function7==0x20){//srai
							int32_t result = (int32_t)R[rs1] >> (imm & 0x1F);
							write_reg(rd,(uint32_t)result);
							PC+=4;
							break;
							}
					}
				case 0x6:{//ori
					uint32_t result = R[rs1] | imm;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x7:{//andi
					uint32_t result = R[rs1] & imm;
					write_reg(rd,result);
					PC += 4;
					break;
					}
				}
			break;
			}
		case 0x17:{//auipc
			write_reg(rd,PC+imm_u);
			PC+=4;
			break;
			}
		case 0x23:{//s指令
			switch(function3){
				case 0x0:{//sb sb rs2 offset(rs1)把rs2的最低一个字节的内容放到DM[rs1+offset]里
					uint32_t addr = R[rs1] + imm_s;
					if(addr>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					DM[addr] = R[rs2] & 0xFF;
					PC += 4;
					break;
					}
				case 0x1:{//sh
					uint32_t addr = R[rs1] + imm_s;
					if((addr&0x1)!=0){
						printf("地址没对齐addr=0x%08x\n",addr);
						exit(1);
						}
					if((addr+1)>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					DM[addr] = R[rs2] & 0xFF;
					DM[addr+1] = (R[rs2]>>8) & 0xFF;
					PC+=4;
					break;
					}
				case 0x2:{//sw sw rs2 offset(rs2)把rs2的内容放到DM[addr]及后面共4个字节里
					uint32_t addr = R[rs1] + imm_s;
					if((addr&0x3)!=0){
						printf("地址没对齐addr=0x%08x\n",addr);
						exit(1);
						}
					if((addr+3)>=1024){
						printf("内存访问越界addr=0x%08x\n",addr);
						exit(1);
						}
					DM[addr] = R[rs2] & 0xFF;
					DM[addr+1] = (R[rs2]>>8) & 0xFF;
					DM[addr+2] = (R[rs2]>>16) & 0xFF;
					DM[addr+3] = (R[rs2]>>24) & 0xFF;
					PC += 4;
					break;
					}
				}
			break;
			}
		case 0x33:{//属于R指令
			switch(function3){
				case 0x0:{
					if(function7==0x00){//add
						uint32_t result = R[rs1] + R[rs2];
						write_reg(rd,result);	
						}else if(function7==0x20){//sub
						uint32_t result = R[rs1] - R[rs2];
						write_reg(rd,result);
							}
					PC += 4;
					break;
					}
				case 0x1:{//sll
					uint32_t result = R[rs1] << (R[rs2] & 0x1F);
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x2:{//slt
					uint32_t result = 0;
					if((int32_t)R[rs1]<(int32_t)R[rs2])
						result = 1;
					else
						result = 0;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x3:{//sltu
					uint32_t result = 0;
					if(R[rs1]<R[rs2])
						result = 1;
					else
						result = 0;
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x4:{//xor
					uint32_t result = R[rs1]^R[rs2];
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x5:{
					if(function7==0x00){//srl
						uint32_t result = R[rs1] >> (R[rs2] & 0x1F);
						write_reg(rd,result);
						PC+=4;
						break;
						}else if(function7==0x20){//sra
							int32_t result =  (int32_t)R[rs1] >> (R[rs2] & 0x1F);
							write_reg(rd,(uint32_t)result);
							PC+=4;
							break;
							}
					}
				case 0x6:{//or
					uint32_t result = R[rs1] | R[rs2];
					write_reg(rd,result);
					PC+=4;
					break;
					}
				case 0x7:{//and
					uint32_t result = R[rs1] & R[rs2];
					write_reg(rd,result);
					PC+=4;
					break;
					}
				}
			break;
			}
		case 0x37:{//lui指令就它一个是0x37,所以不用switch（function3）了
			write_reg(rd,imm_u);
			PC += 4;
			break;
			}
		case 0x63:{//Branch指令,这里也不需要对齐，因为imm_b最低位是0,已经对齐好了
			switch(function3){
				case 0x0:{//beq rs1==rs2 jump
					if(R[rs1]==R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				case 0x1:{//bne
					if(R[rs1]!=R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				case 0x4:{//blt
					if((int32_t)R[rs1]<(int32_t)R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				case 0x5:{//bge
					if((int32_t)R[rs1]>=(int32_t)R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				case 0x6:{//bltu
					if(R[rs1]<R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				case 0x7:{//bgeu
					if(R[rs1]>=R[rs2])
						PC+=imm_b;
					else
						PC+=4;
					break;
					}
				}
			break;
			}
		case 0x67:{//jalr,虽说只有1个opcode但是本质是i指令，function3=000,function3！=000是非法的保留指令将来用来拓展的,但这次就不管function3了
			uint32_t target = (R[rs1] + imm) & ~1;//& ~1是riscv的约定俗成是为了向下兼容16位操作程序，让target永远是2的倍数
			write_reg(rd,PC+4);
			PC = target;
			break;
			}
		case 0x6F:{//jal,这里不需要对齐，因为imm_j已经最低位为0了，已经对齐好了
			write_reg(rd,PC+4);
			PC += imm_j;
			break;
			}
		case 0x73:{//断点指令ebreak和ecall
			switch(imm){
				case 0x001:{
					is_ebreak = 1;
					break;
					}
				case 0x000:{
					break;
					}
				}
			break;
			}
		default:{
			printf("未知opcode: 0x%X\n",opcode);
			break;
			}
		}
	};
uint32_t* ref_get_regs(){
	return R;
};
uint8_t* ref_get_dm(){
	return DM;
};
/*int main(){
	printf("---simulation start---\n");
	int cycle = 0;
	while(cycle<256){
		uint32_t old_pc = PC;
		uint32_t inst1 = IM[old_pc] | (IM[old_pc+1]<<8) | (IM[old_pc+2]<<16) | (IM[old_pc+3]<<24);
		ref_inst_cycle();
		printf("Cycle: %2d | PC: %4d->%4d | 执行命令: 0x%08X\n",cycle,old_pc,PC,inst1);
		printf("r1=%2d,r2=%2d,r3=%2d,r8=%2d,r9=%2d\n\n",R[1],R[2],R[3],R[8],R[9]);
		cycle++;
		if(is_ebreak){
			printf("程序结束\n");
			break;
			}
		}
	if((R[8]==511)&(R[9]==255)){
		printf("正确\n");
		}else{
		printf("错误\n");
		}
	printf("---simulation stop---\n");
	return 0;
	}
*/
