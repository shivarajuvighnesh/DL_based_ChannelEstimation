#include "rocc.h"
#include "processor.h"
#include "mmu.h"
#include <cstdint>
#include <cstdio>
#include <cstring>

class channel_est_t : public rocc_t {
public:
    const char* name() const { return "channel_est"; }

    reg_t custom0(processor_t* p, rocc_insn_t insn, reg_t xs1, reg_t xs2) {
        uint8_t funct = insn.funct;

        if (funct == 0) {
            loaded_len = (int32_t)xs2;
            for (int i = 0; i < loaded_len; i++)
                loaded_weights[i] = (int8_t)p->get_mmu()->load<uint8_t>(xs1 + i);
            fprintf(stderr, "[RoCC] Weights loaded: %d bytes\n", loaded_len);
            return 0;
        }
        else if (funct == 1) {
            int32_t n_in = 32;
            int32_t n_out = loaded_len / n_in;
            int8_t input[256];
            for (int i = 0; i < n_in; i++)
                input[i] = (int8_t)p->get_mmu()->load<uint8_t>(xs1 + i);
            int32_t out[256] = {0};
            for (int j = 0; j < n_out; j++) {
                int32_t acc = 0;
                for (int i = 0; i < n_in; i++)
                    acc += (int32_t)loaded_weights[j*n_in+i] * (int32_t)input[i];
                out[j] = acc > 0 ? acc : 0;
            }
            for (int j = 0; j < n_out; j++)
                p->get_mmu()->store<uint32_t>(xs2 + j*4, (uint32_t)out[j]);
            fprintf(stderr, "[RoCC] Inference done. out[2]=%d out[3]=%d\n", out[2], out[3]);
            return (reg_t)n_out;
        }
        else if (funct == 2) {
            int32_t N = (int32_t)xs2;
            reg_t addr_A = xs1;
            reg_t addr_B = xs1 + N*N*4;
            reg_t addr_C = xs1 + N*N*4*2;
            fprintf(stderr, "[RoCC] Matrix multiply %dx%d\n", N, N);
            int32_t A[16][16], B[16][16], C[16][16];
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++) {
                    A[i][j] = (int32_t)p->get_mmu()->load<uint32_t>(addr_A + (i*N+j)*4);
                    B[i][j] = (int32_t)p->get_mmu()->load<uint32_t>(addr_B + (i*N+j)*4);
                    C[i][j] = 0;
                }
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++)
                    for (int k = 0; k < N; k++)
                        C[i][j] += A[i][k] * B[k][j];
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++)
                    p->get_mmu()->store<uint32_t>(addr_C + (i*N+j)*4, (uint32_t)C[i][j]);
            fprintf(stderr, "[RoCC] MatMul done. C[0][0]=%d\n", C[0][0]);
            return 0;
        }
        else if (funct == 3) {
            int32_t N = (int32_t)xs2;
            fprintf(stderr, "[RoCC] Matrix inversion %dx%d\n", N, N);
            float A[8][8], L[8][8], U[8][8];
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++) {
                    A[i][j] = (float)(int32_t)p->get_mmu()->load<uint32_t>(xs1 + (i*N+j)*4);
                    L[i][j] = (i == j) ? 1.0f : 0.0f;
                    U[i][j] = 0.0f;
                }
            for (int k = 0; k < N; k++) {
                for (int i = k+1; i < N; i++)
                    A[i][k] = A[i][k] / A[k][k];
                for (int j = k+1; j < N; j++)
                    for (int i = k+1; i < N; i++)
                        A[i][j] = A[i][j] - A[i][k] * A[k][j];
            }
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++) {
                    if (i > j) L[i][j] = A[i][j];
                    else       U[i][j] = A[i][j];
                }
            float Ainv[8][8] = {0};
            for (int col = 0; col < N; col++) {
                float y[8] = {0};
                for (int i = 0; i < N; i++) {
                    y[i] = (i == col) ? 1.0f : 0.0f;
                    for (int j = 0; j < i; j++)
                        y[i] -= L[i][j] * y[j];
                }
                float x[8] = {0};
                for (int i = N-1; i >= 0; i--) {
                    x[i] = y[i];
                    for (int j = i+1; j < N; j++)
                        x[i] -= U[i][j] * x[j];
                    x[i] /= U[i][i];
                }
                for (int i = 0; i < N; i++)
                    Ainv[i][col] = x[i];
            }
            for (int i = 0; i < N; i++)
                for (int j = 0; j < N; j++)
                    p->get_mmu()->store<uint32_t>(xs1 + (i*N+j)*4, (uint32_t)(int32_t)(Ainv[i][j]*1000));
            fprintf(stderr, "[RoCC] MatInv done. Ainv[0][0]=%d (x1000)\n", (int32_t)(Ainv[0][0]*1000));
            return 0;
        }
        return 0;
    }

    int8_t  loaded_weights[65536];
    int32_t loaded_len = 0;
};
REGISTER_EXTENSION(channel_est, []() { return new channel_est_t; });
