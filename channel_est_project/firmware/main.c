#include "rocc.h"
#include <stdint.h>

volatile uint64_t tohost;
volatile uint64_t fromhost;

void htif_putchar(char c) {
    volatile int i;
    for (i = 0; i < 1000; i++); // small delay
    tohost = 0x0101000000000000ULL | (unsigned char)c;
    for (i = 0; i < 1000; i++); // wait
}

void htif_print(const char* s) {
    while (*s) htif_putchar(*s++);
}

void htif_print_int(int32_t n) {
    if (n < 0) { htif_putchar('-'); n = -n; }
    if (n >= 10) htif_print_int(n / 10);
    htif_putchar('0' + (n % 10));
}

static void* my_memcpy(void* dst, const void* src, int n) {
    char* d = (char*)dst;
    const char* s = (const char*)src;
    while(n--) *d++ = *s++;
    return dst;
}
#define memcpy my_memcpy

#include "../include/weights.h"

static int8_t sram_fc1_w[32*64], sram_fc1_b[64];
static int8_t sram_fc2_w[64*64], sram_fc2_b[64];
static int8_t sram_fc3_w[64*128], sram_fc3_b[128];
static int8_t pilot_input[32];
static int32_t channel_estimate[128];

void boot_load_weights(void) {
    my_memcpy(sram_fc1_w, fc1_weight, fc1_weight_len);
    my_memcpy(sram_fc1_b, fc1_bias, fc1_bias_len);
    my_memcpy(sram_fc2_w, fc2_weight, fc2_weight_len);
    my_memcpy(sram_fc2_b, fc2_bias, fc2_bias_len);
    my_memcpy(sram_fc3_w, fc3_weight, fc3_weight_len);
    my_memcpy(sram_fc3_b, fc3_bias, fc3_bias_len);
}

void run_channel_estimation(void) {
    tohost = 0;
    fromhost = 0;

    register long a0 asm("a0");
    register long a1 asm("a1");
    register long result asm("a2");

    a0 = (long)sram_fc1_w;
    a1 = (long)fc1_weight_len;
    ROCC_LOAD_WEIGHTS(result, a0, a1);

    a0 = (long)pilot_input;
    a1 = (long)channel_estimate;
    ROCC_RUN_INFERENCE(result, a0, a1);
}
int main(void) {
    boot_load_weights();
    htif_print("Weights loaded.\n");
    for (int i = 0; i < 32; i++)
        pilot_input[i] = (int8_t)(i - 16);
    htif_print("Before RoCC.\n");
    run_channel_estimation();
    htif_print("After RoCC.\n");
    htif_print("Channel estimate[0] = ");
    htif_print_int(channel_estimate[2]);
    htif_putchar('\n');
    htif_print("Channel estimate[1] = ");
    htif_print_int(channel_estimate[3]);
    htif_putchar('\n');
    tohost = 1;
    while(1);
    return 0;
}

__attribute__((naked)) void _start() {
    __asm__ volatile(
        "la sp, _stack_top\n"
        "call main\n"
        "unimp\n"
    );
}
