#include <stdint.h>

static uint32_t input[16] = {
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
};

static uint32_t x[16];

static uint32_t rotl(uint32_t v, uint8_t n)
{
    return (v << n) | (v >> (32 - n));
}

static void quarter(uint8_t a, uint8_t b, uint8_t c, uint8_t d)
{
    x[a] += x[b];
    x[d] = rotl(x[d] ^ x[a], 16);
    x[c] += x[d];
    x[b] = rotl(x[b] ^ x[c], 12);
    x[a] += x[b];
    x[d] = rotl(x[d] ^ x[a], 8);
    x[c] += x[d];
    x[b] = rotl(x[b] ^ x[c], 7);
}

uint32_t bench(uint32_t reps)
{
    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < 16; i++) {
            x[i] = input[i];
        }

        for (uint8_t i = 0; i < 10; i++) {
            quarter(0, 4, 8, 12);
            quarter(1, 5, 9, 13);
            quarter(2, 6, 10, 14);
            quarter(3, 7, 11, 15);
            quarter(0, 5, 10, 15);
            quarter(1, 6, 11, 12);
            quarter(2, 7, 8, 13);
            quarter(3, 4, 9, 14);
        }

        for (uint8_t i = 0; i < 16; i++) {
            x[i] += input[i];
        }

        for (uint8_t i = 0; i < 8; i++) {
            input[i + 4] = x[i];
        }
    }

    return x[0];
}
