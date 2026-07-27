CC = riscv64-unknown-elf-gcc
CFLAGS = -O2 -march=rv64gc -mabi=lp64d -I include -I firmware -ffreestanding -nostdlib -T link.ld -mcmodel=medany
TARGET = channel_est.elf
SRCS = firmware/main.c

all: $(TARGET)

$(TARGET): $(SRCS)
	$(CC) $(CFLAGS) -o $@ $^

run: $(TARGET)
	spike --isa=rv64gc --extlib=/home/vighnesh_shivaraju/libroccchannel.so --extension=channel_est $(TARGET)

clean:
	rm -f $(TARGET)
