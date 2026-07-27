#ifndef ROCC_H
#define ROCC_H

#define ROCC_INSTRUCTION_R_R_R(rd, rs1, rs2, funct)  \
  asm volatile (                                        \
    ".insn r 0b0001011, 7, " #funct ", %0, %1, %2"    \
    : "=r"(rd) : "r"(rs1), "r"(rs2) : "memory")

#define ROCC_LOAD_WEIGHTS(rd, weight_addr, weight_len) \
  ROCC_INSTRUCTION_R_R_R(rd, weight_addr, weight_len, 0)

#define ROCC_RUN_INFERENCE(rd, input_addr, output_addr) \
  ROCC_INSTRUCTION_R_R_R(rd, input_addr, output_addr, 1)

#define ROCC_DOT_PRODUCT(rd, vec_a_addr, vec_b_len) \
  ROCC_INSTRUCTION_R_R_R(rd, vec_a_addr, vec_b_len, 2)

#endif
