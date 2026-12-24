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

static Vector rotate_vector(int32_t angle)
{
    Vector vector = { gain, 0 };
    uint8_t shift = 0;

    for (int32_t step : angles) {
        Vector change = { vector.y >> shift, vector.x >> shift };

        if (angle >= 0) {
            vector = { vector.x - change.x, vector.y + change.y };
            angle -= step;
        } else {
            vector = { vector.x + change.x, vector.y - change.y };
            angle += step;
        }

        shift++;
    }

    return vector;
}

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        int32_t angle = -400000000 + static_cast<int32_t>(answer & 0xFFFF);

        for (uint8_t i = 0; i < 16; i++) {
            answer = answer * 31 + static_cast<uint32_t>(rotate_vector(angle).y);
            angle += 50000000;
        }
    }

    return answer;
}
