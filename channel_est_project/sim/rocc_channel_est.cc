#include "rocc.h"
#include "processor.h"
#include "mmu.h"
#include "mmu.h"
#include <cstdint>
#include <cstring>
#include <cstdio>

class channel_est_t : public rocc_t {
public:
    const char* name() const { return "channel_est"; }

    reg_t custom0(processor_t* p, rocc_insn_t insn, reg_t xs1, reg_t xs2) {
        uint8_t funct = insn.funct;

        if (funct == 0) {
            loaded_len = (int32_t)xs2;
            for (int i = 0; i < loaded_len; i++)
                loaded_weights[i] = (int8_t)p->get_mmu()->load_uint8(xs1 + i);
            fprintf(stderr, "[RoCC] Weights loaded: %d bytes\n", loaded_len);
            return 0;
        }
        else if (funct == 1) {
            int32_t n_in = 32;
            int32_t n_out = loaded_len / n_in;
            int8_t input[256];
            for (int i = 0; i < n_in; i++)
                input[i] = (int8_t)p->get_mmu()->load_uint8(xs1 + i);
            int32_t out[256] = {0};
            for (int j = 0; j < n_out; j++) {
                int32_t acc = 0;
                for (int i = 0; i < n_in; i++)
                    acc += (int32_t)loaded_weights[j*n_in+i] * (int32_t)input[i];
                out[j] = acc > 0 ? acc : 0;
            }
            for (int j = 0; j < n_out; j++)
                p->get_mmu()->store_uint32(xs2 + j*4, (uint32_t)out[j]);
            fprintf(stderr, "[RoCC] Inference done. out[0]=%d\n", out[0]);
            return (reg_t)n_out;
        }
        return 0;
    }

    int8_t  loaded_weights[65536];
    int32_t loaded_len = 0;
};

REGISTER_EXTENSION(channel_est, []() { return new channel_est_t; });
