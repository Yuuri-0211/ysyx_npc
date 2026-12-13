#include "VRV32I.h"
#include "verilated.h" 
#include "nvboard.h"
//difftest part
#ifdef ENABLE_DIFFTEST
#include "VRV32I___024root.h"
#include "stdio.h"

extern void ref_load_rom(const char* filename);
extern void ref_inst_cycle();
extern uint32_t* ref_get_regs();
extern uint8_t* ref_get_dm();
extern int is_ebreak;
#endif
//difftest part


static TOP_NAME dut;

void nvboard_bind_all_pins(TOP_NAME* RV32I);//连接引脚用的
//clk和rst不允许使用板子上的开关，只能用代码来操作
static void single_cycle(){
	dut.clk = 0;
	dut.eval();
	dut.clk = 1;
	dut.eval();
}

static void reset(int n){
	dut.rst = 1;
	while(n-- > 0) single_cycle();
	dut.rst = 0;
}

int main(){
	nvboard_bind_all_pins(&dut);
	nvboard_init();//图形界面
	reset(10);
#ifdef ENABLE_DIFFTEST
//difftest	
	ref_load_rom("vsrc/rom_data.hex");
	int cycle_cnt = 1;
	int max_cycles = 100;
	while(cycle_cnt < max_cycles){
	//硬件执行一次
		single_cycle();
	//软件执行一次
		ref_inst_cycle();
	//取双方通用寄存器（GPR）
		uint32_t* ref_regs = ref_get_regs();
		uint32_t* dut_regs = (uint32_t*)&dut.rootp->RV32I__DOT__u_reg_files__DOT__reg_files_mem;
		uint8_t* ref_dm   = ref_get_dm();
		uint8_t* dut_dm   = (uint8_t*)&dut.rootp->RV32I__DOT__u_data_memory__DOT__ram_mem;
	//对比
		int isdiff = 0;
		for(int i=0;i<32;i++){//一共就32个GPR所以就小于32
			if(dut_regs[i]!=ref_regs[i]){
				printf("error REG different! Cycle : %d,REG[%d]:DUT=%d,REF=%d\n",
				cycle_cnt,i,dut_regs[i],ref_regs[i]);
				isdiff = 1;
				break;
			}
		}
		if(!isdiff){
			for(int i=0;i<1024;i++){//一共就1024个byte所以就小于1024，后面再改把，这次的dm毕竟比较小
				if(dut_dm[i]!=ref_dm[i]){
					printf("error DM different! Cycle : %d,DM[%d]:DUT=%d,REF=%d\n",
					cycle_cnt,i,dut_dm[i],ref_dm[i]);
					isdiff = 1;
					break;
				}
			}
		}
		if(is_ebreak){
			printf("\n================================\n");
			printf("e_break发力了,cycle=%d",cycle_cnt);
			printf("\n================================\n");
			break;
		}
		if(isdiff){
			printf("Simulation stop\n");
			break;
		}else{
			printf("Cycle %2d | pass | r0=%2d r1=%2d r2=%2d r3=%2d r4=%2d r5=%2d\n",
			cycle_cnt,dut_regs[0],dut_regs[1],dut_regs[2],dut_regs[3],dut_regs[4],dut_regs[5]);
		}
		cycle_cnt++;
	}
	if(cycle_cnt==max_cycles){
		printf("\n完成所有周期\n");	
	}
	return 0;
//difftest
#else

	while(1){
		nvboard_update();
		single_cycle();
	}
	
#endif
			

}
