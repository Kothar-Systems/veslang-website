#include <stdint.h>

#define TAPS 16
#define SAMPLES 64

static const int16_t taps[TAPS] = {
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
};

static int16_t in[SAMPLES + TAPS];
static int16_t out[SAMPLES];

static int16_t saturate(int32_t v)
{
    if (v > 32767) {
        return 32767;
    }

    if (v < -32768) {
        return -32768;
    }

    return (int16_t)v;
}

static void filter(void)
{
    for (uint8_t n = 0; n < SAMPLES; n++) {
        int32_t sum = 16384;

        for (uint8_t t = 0; t < TAPS; t++) {
            sum += (int32_t)taps[t] * in[n + t];
        }

        out[n] = saturate(sum >> 15);
    }
}

uint32_t bench(uint32_t reps)
{
    uint32_t seed = 1;
    uint32_t sum = 0;

    for (uint8_t i = 0; i < SAMPLES + TAPS; i++) {
        seed = seed * 1103515245 + 12345;
        in[i] = (int16_t)((int32_t)(seed >> 16 & 0x7FFF) - 16384);
    }

    for (uint32_t r = 0; r < reps; r++) {
        filter();

        for (uint8_t i = 0; i < SAMPLES; i++) {
            sum = sum * 31 + (uint16_t)out[i];
        }

        in[r % SAMPLES] = out[(r + 7) % SAMPLES];
    }

    return sum;
}
