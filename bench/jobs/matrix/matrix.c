#include <stdint.h>

#define SIDE 6

static int32_t left[SIDE][SIDE];
static int32_t right[SIDE][SIDE];
static int32_t product[SIDE][SIDE];

static void multiply_matrices(void)
{
    for (uint8_t i = 0; i < SIDE; i++) {
        for (uint8_t j = 0; j < SIDE; j++) {
            int64_t dot_product = 0;

            for (uint8_t k = 0; k < SIDE; k++) {
                dot_product += (int64_t)left[i][k] * right[k][j];
            }

            product[i][j] = (int32_t)(dot_product >> 16);
        }
    }
}

uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint8_t i = 0; i < SIDE; i++) {
        for (uint8_t j = 0; j < SIDE; j++) {
            left[i][j] = ((int32_t)(i * 5 + j * 3) % 11 - 5) * 1800;
            right[i][j] = i == j ? 65536 : 0;
        }
    }

    for (uint32_t round = 0; round < rounds; round++) {
        multiply_matrices();

        for (uint8_t i = 0; i < SIDE; i++) {
            for (uint8_t j = 0; j < SIDE; j++) {
                right[i][j] = product[i][j] + (i == j ? 65536 : 0);
                answer = answer * 31 + (uint32_t)product[i][j];
                left[i][j] = (int32_t)(answer & 0x3FFF) - 0x2000;
            }
        }
    }

    return answer;
}
