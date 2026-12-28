#include "rocc.h"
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

// Test matrices (4x4)
// A = [[1,2,3,4],[5,6,7,8],[9,10,11,12],[13,14,15,16]]
// B = [[1,0,0,0],[0,1,0,0],[0,0,1,0],[0,0,0,1]] (identity)
// C = A x B = A
static int32_t mat_A[16] = {
    1,2,3,4,
    5,6,7,8,
    9,10,11,12,
    13,14,15,16
};
static int32_t mat_B[16] = {
    1,0,0,0,
    0,1,0,0,
    0,0,1,0,
    0,0,0,1
};
static int32_t mat_C[16] = {0};

// Invertible 3x3 matrix for inversion test
// A = [[2,1,0],[1,3,1],[0,1,2]]
// Known inverse x1000: [[500,-200,100],[-200,400,-200],[100,-200,500]]
static int32_t mat_inv[9] = {
    2,1,0,
    1,3,1,
    0,1,2
};

void run_matmul(void) {
    register long a0 asm("a0");
    register long a1 asm("a1");
    register long result asm("a2");
    // Pass: xs1=addr of A, xs2=N (layout: A then B then C contiguous)
    // We need A, B, C contiguous — copy to a buffer
    static int32_t buf[48]; // 3 * 4x4 matrices
    for (int i = 0; i < 16; i++) buf[i]    = mat_A[i];
    for (int i = 0; i < 16; i++) buf[16+i] = mat_B[i];
    for (int i = 0; i < 16; i++) buf[32+i] = 0;
    a0 = (long)buf;
    a1 = 4; // N=4
    ROCC_INSTRUCTION_R_R_R(result, a0, a1, 2); // funct=2 matrix multiply
    // Read result back
    for (int i = 0; i < 16; i++) mat_C[i] = buf[32+i];
}

void run_matinv(void) {
    register long a0 asm("a0");
    register long a1 asm("a1");
    register long result asm("a2");
    a0 = (long)mat_inv;
    a1 = 3; // N=3
    ROCC_INSTRUCTION_R_R_R(result, a0, a1, 3); // funct=3 matrix inversion
}

int main(void) {
    // Test 1: Matrix Multiply
    htif_print("=== Matrix Multiply Test ===\n");
    htif_print("A x I = A (identity multiply)\n");
    run_matmul();
    htif_print("C[0][0] = "); htif_print_int(mat_C[0]);  htif_putchar('\n');
    htif_print("C[0][1] = "); htif_print_int(mat_C[1]);  htif_putchar('\n');
    htif_print("C[1][0] = "); htif_print_int(mat_C[4]);  htif_putchar('\n');
    htif_print("C[3][3] = "); htif_print_int(mat_C[15]); htif_putchar('\n');
    htif_print("Expected: 1, 2, 5, 16\n");

    // Test 2: Matrix Inversion
    htif_print("=== Matrix Inversion Test ===\n");
    htif_print("Inverting 3x3 matrix\n");
    run_matinv();
    htif_print("Ainv[0][0] x1000 = "); htif_print_int(mat_inv[0]); htif_putchar('\n');
    htif_print("Ainv[0][1] x1000 = "); htif_print_int(mat_inv[1]); htif_putchar('\n');
    htif_print("Ainv[1][1] x1000 = "); htif_print_int(mat_inv[4]); htif_putchar('\n');
    htif_print("Expected: 500, -200, 400\n");

    htif_print("=== Step 9 Complete ===\n");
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
