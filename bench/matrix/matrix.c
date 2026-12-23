#include <stdint.h>

#define N 6

static int32_t a[N][N];
static int32_t b[N][N];
static int32_t c[N][N];

static void multiply(void)
{
    for (uint8_t i = 0; i < N; i++) {
        for (uint8_t j = 0; j < N; j++) {
            int64_t sum = 0;

            for (uint8_t k = 0; k < N; k++) {
                sum += (int64_t)a[i][k] * b[k][j];
            }

            c[i][j] = (int32_t)(sum >> 16);
        }
    }
}

uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint8_t i = 0; i < N; i++) {
        for (uint8_t j = 0; j < N; j++) {
            a[i][j] = ((int32_t)(i * 5 + j * 3) % 11 - 5) * 1800;
            b[i][j] = i == j ? 65536 : 0;
        }
    }

    for (uint32_t r = 0; r < reps; r++) {
        multiply();

        for (uint8_t i = 0; i < N; i++) {
            for (uint8_t j = 0; j < N; j++) {
                b[i][j] = c[i][j] + (i == j ? 65536 : 0);
                sum = sum * 31 + (uint32_t)c[i][j];
            }
        }
    }

    return sum;
}
