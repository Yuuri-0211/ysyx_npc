#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
	
//先定义变量
uint8_t PC = 0;
//uint8_t M[256] = {0};//rom 8位地址，8位数据
uint8_t R[4] = {0};//r0,r1,r2,r3

//hex程序，这里比较短，手打吧
uint8_t M[256] = {//rom 8位地址，8位数据
	0x80,0xB1,0x91,0x01,
	0x17,0x01,0x17,0x01,
	0x17,0x01,0x17,0x01,
	0x17,0x01,0x17,0x01,
	0x17,0x01,0x17,0x01,
	0x17,0x01,0xC0
	};
int program_len = 23;
//核心ref_inst_single()
void ref_inst_cycle(){
	//取址
	uint8_t inst = M[PC];
	//译码
	uint8_t opcode = inst>>6;
	uint8_t rd = (inst>>4) & 0x03;
	uint8_t rs2 = (inst>>2) & 0x03;
	uint8_t rs1 = inst & 0x03;
	//执行与更新PC
	if(opcode == 0x00){
		R[rd] = R[rs2] + R[rs1];
		PC++;//更新PC,后面就不写这个注释了
		}
		else if(opcode == 0x01){
			//io没法操作，直接跳过吧
			PC++;
			}
			else if(opcode == 0x02){
				uint8_t s = (inst>>2) & 0x03;
				uint8_t imm = inst & 0x03;
				R[rd] = imm<<(s<<1);
				PC++;
				}
				else if(opcode == 0x03){
					int8_t offset = (inst>>2) & 0x0F;
					if(offset & 0x08){
						offset = offset | 0xF0;
						}
					if(R[rs2] != 0){
						PC = PC + offset;
						}else{
							PC++;
							}
					}else{
						printf("error: 0x%02X at PC=%d\n",inst,PC);
						exit(1);
						}
	};
uint8_t* ref_get_regs(){
	return R;
	}
/*int main(){
	printf("---sEMU开始---\n");
	int cycle = 1;
	while(cycle < 26){
		uint8_t old_pc = PC;
		ref_inst_cycle();
		printf("Cycle %2d | PC: %2d->%2d | 执行命令： %02X | r0=%2d r1=%2d r2=%2d r3=%2d\n",
		cycle,old_pc,PC,M[old_pc],R[0],R[1],R[2],R[3]);
		cycle++;
		}
	printf("---sEMU结束---\n");
	if(R[0]==55){
			printf("正确\n");
		}else{
			printf("错误\n");
		}
	return 0;
	}
*/
