#include <stdint.h>

static uint32_t input[16] = {
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
};

template <int N>
static void step(uint32_t &a, uint32_t b, uint32_t &d)
{
    a += b;
    d ^= a;
    d = d << N | d >> (32 - N);
}

static void quarter(uint32_t &a, uint32_t &b, uint32_t &c, uint32_t &d)
{
    step<16>(a, b, d);
    step<12>(c, d, b);
    step<8>(a, b, d);
    step<7>(c, d, b);
}

extern "C" uint32_t bench(uint32_t reps)
{
    static uint32_t x[16];

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < 16; i++) {
            x[i] = input[i];
        }

        for (uint8_t i = 0; i < 10; i++) {
            for (uint8_t c = 0; c < 4; c++) {
                quarter(x[c], x[4 + c], x[8 + c], x[12 + c]);
            }

            for (uint8_t c = 0; c < 4; c++) {
                quarter(x[c], x[4 + (c + 1) % 4], x[8 + (c + 2) % 4], x[12 + (c + 3) % 4]);
            }
        }

        for (uint8_t i = 0; i < 16; i++) {
            x[i] += input[i];
        }

        for (uint8_t i = 0; i < 8; i++) {
            input[4 + i] = x[i];
        }
    }

    return x[0];
}
