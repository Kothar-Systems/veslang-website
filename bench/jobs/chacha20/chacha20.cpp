#include <stdint.h>

static uint32_t input[16] = {
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
};

template <int Amount>
static void add_and_rotate(uint32_t &target, uint32_t source, uint32_t &mixed)
{
    target += source;
    mixed ^= target;
    mixed = mixed << Amount | mixed >> (32 - Amount);
}

static void run_quarter_round(uint32_t &a, uint32_t &b, uint32_t &c, uint32_t &d)
{
    add_and_rotate<16>(a, b, d);
    add_and_rotate<12>(c, d, b);
    add_and_rotate<8>(a, b, d);
    add_and_rotate<7>(c, d, b);
}

extern "C" uint32_t bench(uint32_t rounds)
{
    static uint32_t block[16];

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < 16; i++) {
            block[i] = input[i];
        }

        for (uint8_t i = 0; i < 10; i++) {
            for (uint8_t j = 0; j < 4; j++) {
                run_quarter_round(block[j], block[4 + j], block[8 + j], block[12 + j]);
            }

            for (uint8_t j = 0; j < 4; j++) {
                run_quarter_round(
                    block[j],
                    block[4 + (j + 1) % 4],
                    block[8 + (j + 2) % 4],
                    block[12 + (j + 3) % 4]
                );
            }
        }

        for (uint8_t i = 0; i < 16; i++) {
            block[i] += input[i];
        }

        for (uint8_t i = 0; i < 8; i++) {
            input[4 + i] = block[i];
        }
    }

    return block[0];
}
