#ifndef CHANNEL_EST_BUILTINS_H
#define CHANNEL_EST_BUILTINS_H

#include <stdint.h>

// LLVM/Clang compiler support for channel_est RoCC custom instructions
// Custom opcode: 0b0001011 (RISC-V custom-0)
// func3 = 7 (xd=1, xs1=1, xs2=1)
// funct7 selects operation

// Low-level macro using clang inline asm
#define ROCC_INSN(rd, rs1, rs2, funct) \
  __asm__ volatile ( \
    ".insn r 0b0001011, 7, " #funct ", %0, %1, %2\n\t" \
    : "=r"(rd) : "r"(rs1), "r"(rs2) : "memory")

// High-level compiler builtins — clean C function interface
// This is what LLVM backend support provides:
// instead of raw asm macros, you call these like normal functions

static inline uint64_t
ce_load_weights(const int8_t* weight_addr, int32_t weight_len) {
    uint64_t result;
    ROCC_INSN(result, weight_addr, weight_len, 0);
    return result;
}

static inline uint64_t
ce_run_inference(const int8_t* input_addr, int32_t* output_addr) {
    uint64_t result;
    ROCC_INSN(result, input_addr, output_addr, 1);
    return result;
}

static inline uint64_t
ce_matrix_multiply(int32_t* matrices_addr, int32_t N) {
    uint64_t result;
    ROCC_INSN(result, matrices_addr, N, 2);
    return result;
}

static inline uint64_t
ce_matrix_invert(int32_t* matrix_addr, int32_t N) {
    uint64_t result;
    ROCC_INSN(result, matrix_addr, N, 3);
    return result;
}

#endif // CHANNEL_EST_BUILTINS_H
