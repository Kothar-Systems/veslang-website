#include <stdint.h>

static const uint32_t round_constants[64] = {
    0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5, 0x3956C25B, 0x59F111F1, 0x923F82A4, 0xAB1C5ED5,
    0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3, 0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174,
    0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC, 0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA,
    0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7, 0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967,
    0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13, 0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85,
    0xA2BFE8A1, 0xA81A664B, 0xC24B8B70, 0xC76C51A3, 0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070,
    0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5, 0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
    0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208, 0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
};

static const uint32_t first_hash[8] = {
    0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A, 0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
};

static uint32_t schedule[64];

static uint32_t rotate_right(uint32_t value, uint8_t amount)
{
    return (value >> amount) | (value << (32 - amount));
}

static void compress_block(uint32_t hash[8])
{
    uint32_t working[8];

    for (uint8_t i = 16; i < 64; i++) {
        uint32_t early = schedule[i - 15];
        uint32_t late = schedule[i - 2];
        uint32_t sigma0 = rotate_right(early, 7) ^ rotate_right(early, 18) ^ (early >> 3);
        uint32_t sigma1 = rotate_right(late, 17) ^ rotate_right(late, 19) ^ (late >> 10);

        schedule[i] = schedule[i - 16] + sigma0 + schedule[i - 7] + sigma1;
    }

    for (uint8_t i = 0; i < 8; i++) {
        working[i] = hash[i];
    }

    for (uint8_t i = 0; i < 64; i++) {
        uint32_t sigma1 = rotate_right(working[4], 6) ^ rotate_right(working[4], 11)
            ^ rotate_right(working[4], 25);
        uint32_t choice = (working[4] & working[5]) ^ (~working[4] & working[6]);
        uint32_t t1 = working[7] + sigma1 + choice + round_constants[i] + schedule[i];

        uint32_t sigma0 = rotate_right(working[0], 2) ^ rotate_right(working[0], 13)
            ^ rotate_right(working[0], 22);
        uint32_t majority = (working[0] & working[1]) ^ (working[0] & working[2])
            ^ (working[1] & working[2]);

        working[7] = working[6];
        working[6] = working[5];
        working[5] = working[4];
        working[4] = working[3] + t1;
        working[3] = working[2];
        working[2] = working[1];
        working[1] = working[0];
        working[0] = t1 + sigma0 + majority;
    }

    for (uint8_t i = 0; i < 8; i++) {
        hash[i] += working[i];
    }
}

uint32_t bench(uint32_t rounds)
{
    uint32_t digest[8] = { 0 };

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < 8; i++) {
            schedule[i] = digest[i];
            schedule[i + 8] = 0;
            digest[i] = first_hash[i];
        }

        schedule[8] = 0x80000000;
        schedule[15] = 256;

        compress_block(digest);
    }

    return digest[0];
}
