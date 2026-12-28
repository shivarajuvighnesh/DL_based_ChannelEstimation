CC = riscv64-unknown-elf-gcc
CXX = g++
CFLAGS = -O2 -march=rv64gc -mabi=lp64d -I include -I firmware -ffreestanding -nostdlib -T link.ld -mcmodel=medany
SPIKE_INC = -I/home/vighnesh_shivaraju/riscv-isa-sim/riscv \
            -I/home/vighnesh_shivaraju/riscv-isa-sim/softfloat \
            -I/home/vighnesh_shivaraju/riscv-isa-sim/fesvr
SPIKE_LIB = -L/home/vighnesh_shivaraju/riscv-isa-sim/build -lriscv
TARGET = channel_est.elf
PLUGIN = sim/libroccchannel.so

all: $(PLUGIN) $(TARGET)

$(PLUGIN): sim/rocc_channel_est.cc
	$(CXX) -std=c++20 -shared -fPIC -D_GNU_SOURCE -include sys/syscall.h \
	-o $@ $< $(SPIKE_INC) $(SPIKE_LIB)

$(TARGET): firmware/main.c
	$(CC) $(CFLAGS) -o $@ $

run: all
	LD_LIBRARY_PATH=/home/vighnesh_shivaraju/riscv-isa-sim/build \
	spike --extlib=./sim/libroccchannel.so \
	--extension=channel_est --isa=rv64gc $(TARGET)

clean:
	rm -f $(TARGET) $(PLUGIN)
