#include <stdint.h>

#define TAP_COUNT 16
#define SAMPLE_COUNT 64

static const int16_t taps[TAP_COUNT] = {
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
};

static int16_t samples[SAMPLE_COUNT + TAP_COUNT];
static int16_t filtered[SAMPLE_COUNT];

static int16_t saturate_sample(int32_t value)
{
    if (value > 32767) {
        return 32767;
    }

    if (value < -32768) {
        return -32768;
    }

    return (int16_t)value;
}

static void filter_samples(void)
{
    for (uint8_t i = 0; i < SAMPLE_COUNT; i++) {
        int32_t weighted_sum = 16384;

        for (uint8_t j = 0; j < TAP_COUNT; j++) {
            weighted_sum += (int32_t)taps[j] * samples[i + j];
        }

        filtered[i] = saturate_sample(weighted_sum >> 15);
    }
}

uint32_t bench(uint32_t rounds)
{
    uint32_t seed = 1;
    uint32_t answer = 0;

    for (uint8_t i = 0; i < SAMPLE_COUNT + TAP_COUNT; i++) {
        seed = seed * 1103515245 + 12345;
        samples[i] = (int16_t)((int32_t)(seed >> 16 & 0x7FFF) - 16384);
    }

    for (uint32_t round = 0; round < rounds; round++) {
        filter_samples();

        for (uint8_t i = 0; i < SAMPLE_COUNT; i++) {
            answer = answer * 31 + (uint16_t)filtered[i];
        }

        samples[round % SAMPLE_COUNT] = filtered[(round + 7) % SAMPLE_COUNT];
    }

    return answer;
}
