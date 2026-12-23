#include <stdint.h>

#define COUNT 8

static uint8_t packets[COUNT][20];

static uint16_t checksum(const uint8_t *p)
{
    uint32_t sum = 0;

    for (uint8_t i = 0; i < 20; i += 2) {
        sum += ((uint32_t)p[i] << 8) | p[i + 1];
    }

    sum = (sum & 0xFFFF) + (sum >> 16);
    sum = (sum & 0xFFFF) + (sum >> 16);

    return (uint16_t)~sum;
}

static void seal(uint8_t *p)
{
    uint16_t sum;

    p[10] = 0;
    p[11] = 0;
    sum = checksum(p);
    p[10] = (uint8_t)(sum >> 8);
    p[11] = (uint8_t)sum;
}

static uint8_t forward(uint8_t *p)
{
    uint16_t total = (uint16_t)((p[2] << 8) | p[3]);

    if (p[0] != 0x45 || total < 20 || checksum(p) != 0 || p[8] < 2) {
        return 0;
    }

    p[8]--;
    seal(p);

    return 1;
}

uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < COUNT; i++) {
            uint8_t *p = packets[i];

            for (uint8_t j = 0; j < 20; j++) {
                p[j] = (uint8_t)(j * 13 + i);
            }

            p[0] = 0x45;
            p[4] = (uint8_t)(sum >> 8);
            p[5] = (uint8_t)sum;
            p[8] = i == 5 ? 1 : 64;
            seal(p);
        }

        for (uint8_t i = 0; i < COUNT; i++) {
            uint8_t *p = packets[i];

            sum = sum * 31 + forward(p);
            sum += ((uint32_t)p[10] << 8) | p[11];
        }
    }

    return sum;
}
