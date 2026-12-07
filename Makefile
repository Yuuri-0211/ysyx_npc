TOPNAME = RV32I
NXDC_FILES = constr/top.nxdc
INC_PATH ?=
 
VERILATOR = verilator
VERILATOR_CFLAGS += -MMD --build -cc  \
				-O3 --x-assign fast --x-initial fast --noassert
 
BUILD_DIR = ./build
OBJ_DIR = $(BUILD_DIR)/obj_dir
BIN = $(BUILD_DIR)/$(TOPNAME)
 
all:
	@echo "Write this Makefile by your self."
 
default: $(BIN)
 
#$(shell mkdir -p $(BUILD_DIR))
 
# constraint file
SRC_AUTO_BIND = $(abspath $(BUILD_DIR)/auto_bind.cpp)
$(SRC_AUTO_BIND): $(NXDC_FILES)
	mkdir -p $(BUILD_DIR)
	python3 $(NVBOARD_HOME)/scripts/auto_pin_bind.py $^ $@
 
# project source
VSRCS = $(shell find $(abspath ./vsrc) -name "*.v")
CSRCS = $(abspath ./csrc/main.cpp) $(abspath ./csrc/sEMU.cpp)
CSRCS += $(SRC_AUTO_BIND)
 
# rules for NVBoard
include $(NVBOARD_HOME)/scripts/nvboard.mk
 
# rules for verilator
INCFLAGS = $(addprefix -I, $(INC_PATH))
CXXFLAGS += $(INCFLAGS) -DTOP_NAME="\"V$(TOPNAME)\""
 
$(BIN): $(VSRCS) $(CSRCS) $(NVBOARD_ARCHIVE)
	@mkdir -p $(BUILD_DIR)
	@rm -rf $(OBJ_DIR)
	$(VERILATOR) $(VERILATOR_CFLAGS) \
		--top-module $(TOPNAME) $^ \
		$(addprefix -CFLAGS , $(CXXFLAGS) $(EXTRA_CFLAGS)) $(addprefix -LDFLAGS , $(LDFLAGS)) \
		--Mdir $(OBJ_DIR) --exe -o $(abspath $(BIN))
 
all: default
 
run: $(BIN)
	$(MAKE) clean
	$(MAKE) $(BIN)
	@./$(BIN)
difftest:
	$(MAKE) clean
	$(MAKE) EXTRA_CFLAGS=" -DENABLE_DIFFTEST" $(BIN)
	@./$(BIN)
clean:
	rm -rf $(BUILD_DIR)
	rm -f csrc/sEMU csrc/sEMU.o
.PHONY: default all clean run difftest
