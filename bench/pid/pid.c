#include <stdint.h>

#define PROPORTIONAL_GAIN 600
#define INTEGRAL_GAIN 10
#define DERIVATIVE_GAIN 900

static int32_t limit_value(int32_t value, int32_t limit)
{
    if (value > limit) {
        return limit;
    }

    if (value < -limit) {
        return -limit;
    }

    return value;
}

uint32_t bench(uint32_t rounds)
{
    int32_t position = 0;
    int32_t velocity = 0;
    int32_t integral = 0;
    int32_t last_error = 0;
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        int32_t target = (round & 1) == 0 ? 8000 : -8000;

        for (uint8_t step = 0; step < 100; step++) {
            int32_t error = target - position;
            int32_t drive;

            integral = limit_value(integral + error, 200000);
            drive = PROPORTIONAL_GAIN * error + INTEGRAL_GAIN * integral
                + DERIVATIVE_GAIN * (error - last_error);
            drive = limit_value(drive >> 10, 4000);
            last_error = error;

            velocity += (drive - velocity) >> 3;
            position = limit_value(position + (velocity >> 4), 20000);

            answer = answer * 31 + (uint32_t)position;
        }
    }

    return answer;
}
