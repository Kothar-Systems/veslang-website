#include <stdint.h>

#define STEP_COUNT 24
#define GAIN 163008219

static const int32_t angles[STEP_COUNT] = {
    210828714, 124459457, 65760959, 33381290, 16755422, 8385879, 4193963, 2097109,
    1048571, 524287, 262144, 131072, 65536, 32768, 16384, 8192,
    4096, 2048, 1024, 512, 256, 128, 64, 32,
};

static int32_t compute_sine(int32_t angle)
{
    int32_t x = GAIN;
    int32_t y = 0;

    for (uint8_t i = 0; i < STEP_COUNT; i++) {
        int32_t x_change = y >> i;
        int32_t y_change = x >> i;

        if (angle >= 0) {
            x -= x_change;
            y += y_change;
            angle -= angles[i];
        } else {
            x += x_change;
            y -= y_change;
            angle += angles[i];
        }
    }

    return y;
}

uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        int32_t angle = -400000000 + (int32_t)(answer & 0xFFFF);

        for (uint8_t i = 0; i < 16; i++) {
            answer = answer * 31 + (uint32_t)compute_sine(angle);
            angle += 50000000;
        }
    }

    return answer;
}
