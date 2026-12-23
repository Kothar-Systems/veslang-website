#include <stdint.h>

#define STEPS 24
#define GAIN 163008219

static const int32_t angles[STEPS] = {
    210828714, 124459457, 65760959, 33381290, 16755422, 8385879, 4193963, 2097109,
    1048571, 524287, 262144, 131072, 65536, 32768, 16384, 8192,
    4096, 2048, 1024, 512, 256, 128, 64, 32,
};

static int32_t sine(int32_t angle)
{
    int32_t x = GAIN;
    int32_t y = 0;

    for (uint8_t i = 0; i < STEPS; i++) {
        int32_t dx = y >> i;
        int32_t dy = x >> i;

        if (angle >= 0) {
            x -= dx;
            y += dy;
            angle -= angles[i];
        } else {
            x += dx;
            y -= dy;
            angle += angles[i];
        }
    }

    return y;
}

uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        int32_t angle = -400000000 + (int32_t)(sum & 0xFFFF);

        for (uint8_t i = 0; i < 16; i++) {
            sum = sum * 31 + (uint32_t)sine(angle);
            angle += 50000000;
        }
    }

    return sum;
}
