#include <stdint.h>

static uint32_t input[16] = {
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
};

static uint32_t block[16];

static uint32_t rotate_left(uint32_t value, uint8_t amount)
{
    return (value << amount) | (value >> (32 - amount));
}

static void run_quarter_round(uint8_t a, uint8_t b, uint8_t c, uint8_t d)
{
    block[a] += block[b];
    block[d] = rotate_left(block[d] ^ block[a], 16);

    block[c] += block[d];
    block[b] = rotate_left(block[b] ^ block[c], 12);

    block[a] += block[b];
    block[d] = rotate_left(block[d] ^ block[a], 8);

    block[c] += block[d];
    block[b] = rotate_left(block[b] ^ block[c], 7);
}

uint32_t bench(uint32_t rounds)
{
    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < 16; i++) {
            block[i] = input[i];
        }

        for (uint8_t i = 0; i < 10; i++) {
            run_quarter_round(0, 4, 8, 12);
            run_quarter_round(1, 5, 9, 13);
            run_quarter_round(2, 6, 10, 14);
            run_quarter_round(3, 7, 11, 15);

            run_quarter_round(0, 5, 10, 15);
            run_quarter_round(1, 6, 11, 12);
            run_quarter_round(2, 7, 8, 13);
            run_quarter_round(3, 4, 9, 14);
        }

        for (uint8_t i = 0; i < 16; i++) {
            block[i] += input[i];
        }

        for (uint8_t i = 0; i < 8; i++) {
            input[i + 4] = block[i];
        }
    }

    return block[0];
}
