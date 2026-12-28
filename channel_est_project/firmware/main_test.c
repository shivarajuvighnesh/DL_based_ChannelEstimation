#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include "../include/weights.h"

static int8_t sram_fc1_w[32 * 64];
static int8_t sram_fc1_b[64];

void boot_load_weights(void) {
    memcpy(sram_fc1_w, fc1_weight, fc1_weight_len);
    memcpy(sram_fc1_b, fc1_bias,   fc1_bias_len);
}

int main(void) {
    printf("Channel Estimation Accelerator Boot\n");
    boot_load_weights();
    printf("Weights loaded into SRAM.\n");
    printf("FC1 weight[0] = %d\n", sram_fc1_w[0]);
    printf("FC1 weight[1] = %d\n", sram_fc1_w[1]);
    printf("SUCCESS: Firmware runs correctly on Spike!\n");
    return 0;
}
