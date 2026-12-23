#include <stdint.h>

#define KP 600
#define KI 10
#define KD 900

static int32_t clamp(int32_t v, int32_t limit)
{
    if (v > limit) {
        return limit;
    }

    if (v < -limit) {
        return -limit;
    }

    return v;
}

uint32_t bench(uint32_t reps)
{
    int32_t position = 0;
    int32_t velocity = 0;
    int32_t integral = 0;
    int32_t last = 0;
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        int32_t target = (r & 1) == 0 ? 8000 : -8000;

        for (uint8_t step = 0; step < 100; step++) {
            int32_t error = target - position;
            int32_t drive;

            integral = clamp(integral + error, 200000);
            drive = clamp((KP * error + KI * integral + KD * (error - last)) >> 10, 4000);
            last = error;
            velocity += (drive - velocity) >> 3;
            position = clamp(position + (velocity >> 4), 20000);
            sum = sum * 31 + (uint32_t)position;
        }
    }

    return sum;
}
