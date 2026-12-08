#include "VRV32I.h"
#include "verilated.h" 
#include "nvboard.h"
//difftest part
#ifdef ENABLE_DIFFTEST
//#include "VsCPU___024root.h"
#include "stdio.h"

extern void ref_inst_cycle();
extern uint8_t* ref_get_regs();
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
	int cycle_cnt = 1;
	int max_cycles = 26;
	while(cycle_cnt < max_cycles){
	//硬件执行一次
		single_cycle();
	//软件执行一次
		ref_inst_cycle();
	//取双方通用寄存器（GPR）
		uint8_t* ref_regs = ref_get_regs();
		uint8_t* dut_regs = (uint8_t*)&dut.rootp->sCPU__DOT__u_reg_files__DOT__reg_files_mem;
	//对比
		int isdiff = 0;
		for(int i=0;i<4;i++){//一共就4个GPR所以就小于4
			if(dut_regs[i]!=ref_regs[i]){
				printf("error different! Cycle : %d,REG[%d]:DUT=%d,REF=%d\n",
				cycle_cnt,i,dut_regs[i],ref_regs[i]);
				isdiff = 1;
				break;
			}
		}
		if(isdiff){
			printf("Simulation stop\n");
			break;
		}else{
			printf("Cycle %2d | pass | r0=%2d r1=%2d r2=%2d r3=%2d\n",
			cycle_cnt,dut_regs[0],dut_regs[1],dut_regs[2],dut_regs[3]);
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
