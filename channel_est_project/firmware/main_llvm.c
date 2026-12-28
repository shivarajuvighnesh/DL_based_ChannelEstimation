#include "channel_est_builtins.h"
#include <stdint.h>

volatile uint64_t tohost;
volatile uint64_t fromhost;

void htif_putchar(char c) {
    volatile int i;
    for (i = 0; i < 1000; i++);
    tohost = 0x0101000000000000ULL | (unsigned char)c;
    for (i = 0; i < 1000; i++);
}
void htif_print(const char* s) { while (*s) htif_putchar(*s++); }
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

static int8_t  sram_fc1_w[32*64];
static int8_t  pilot_input[32];
static int32_t channel_estimate[128];

// Matrix test buffers
static int32_t mat_buf[48];  // 3 x 4x4 matrices
static int32_t mat_inv[9];   // 3x3 matrix for inversion

int main(void) {
    // ── FC layer inference using LLVM builtins ──
    my_memcpy(sram_fc1_w, fc1_weight, fc1_weight_len);
    for (int i = 0; i < 32; i++)
        pilot_input[i] = (int8_t)(i - 16);

    htif_print("=== LLVM Builtin: Load Weights ===\n");
    ce_load_weights(sram_fc1_w, fc1_weight_len);

    htif_print("=== LLVM Builtin: Run Inference ===\n");
    ce_run_inference(pilot_input, channel_estimate);

    htif_print("Channel estimate[2] = ");
    htif_print_int(channel_estimate[2]);
    htif_putchar('\n');
    htif_print("Channel estimate[3] = ");
    htif_print_int(channel_estimate[3]);
    htif_putchar('\n');

    // ── Matrix multiply using LLVM builtins ──
    htif_print("=== LLVM Builtin: Matrix Multiply ===\n");
    // A = 4x4, B = identity
    int32_t A[16] = {1,2,3,4, 5,6,7,8, 9,10,11,12, 13,14,15,16};
    int32_t B[16] = {1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1};
    for (int i = 0; i < 16; i++) mat_buf[i]    = A[i];
    for (int i = 0; i < 16; i++) mat_buf[16+i] = B[i];
    for (int i = 0; i < 16; i++) mat_buf[32+i] = 0;

    ce_matrix_multiply(mat_buf, 4);

    htif_print("C[0][0] = "); htif_print_int(mat_buf[32]); htif_putchar('\n');
    htif_print("C[3][3] = "); htif_print_int(mat_buf[47]); htif_putchar('\n');
    htif_print("Expected: 1, 16\n");

    // ── Matrix inversion using LLVM builtins ──
    htif_print("=== LLVM Builtin: Matrix Invert ===\n");
    mat_inv[0]=2; mat_inv[1]=1; mat_inv[2]=0;
    mat_inv[3]=1; mat_inv[4]=3; mat_inv[5]=1;
    mat_inv[6]=0; mat_inv[7]=1; mat_inv[8]=2;

    ce_matrix_invert(mat_inv, 3);

    htif_print("Ainv[0][0] x1000 = "); htif_print_int(mat_inv[0]); htif_putchar('\n');
    htif_print("Ainv[1][1] x1000 = "); htif_print_int(mat_inv[4]); htif_putchar('\n');
    htif_print("Expected: 500, 400\n");

    htif_print("=== LLVM Compiler Support: DONE ===\n");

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
