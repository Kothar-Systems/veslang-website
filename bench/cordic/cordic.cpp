#include <stdint.h>

static constexpr int32_t angles[24] = {
    210828714, 124459457, 65760959, 33381290, 16755422, 8385879, 4193963, 2097109,
    1048571, 524287, 262144, 131072, 65536, 32768, 16384, 8192,
    4096, 2048, 1024, 512, 256, 128, 64, 32,
};

static constexpr int32_t gain = 163008219;

struct Vector {
    int32_t x;
    int32_t y;
};

static Vector rotate(int32_t angle)
{
    Vector v = { gain, 0 };
    uint8_t i = 0;

    for (int32_t step : angles) {
        Vector d = { v.y >> i, v.x >> i };

        if (angle >= 0) {
            v = { v.x - d.x, v.y + d.y };
            angle -= step;
        } else {
            v = { v.x + d.x, v.y - d.y };
            angle += step;
        }

        i++;
    }

    return v;
}

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        int32_t angle = -400000000 + static_cast<int32_t>(sum & 0xFFFF);

        for (uint8_t i = 0; i < 16; i++) {
            sum = sum * 31 + static_cast<uint32_t>(rotate(angle).y);
            angle += 50000000;
        }
    }

    return sum;
}
