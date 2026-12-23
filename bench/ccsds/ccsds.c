#include <stdint.h>

#define PAYLOAD 48
#define SIZE (6 + PAYLOAD + 2)
#define APID 0x123

static uint8_t packet[SIZE];

static uint16_t crc16(const uint8_t *p, uint8_t n)
{
    uint16_t crc = 0xFFFF;

    for (uint8_t i = 0; i < n; i++) {
        crc ^= (uint16_t)(p[i] << 8);

        for (uint8_t k = 0; k < 8; k++) {
            if (crc & 0x8000) {
                crc = (uint16_t)((crc << 1) ^ 0x1021);
            } else {
                crc = (uint16_t)(crc << 1);
            }
        }
    }

    return crc;
}

static void put16(uint8_t at, uint16_t v)
{
    packet[at] = (uint8_t)(v >> 8);
    packet[at + 1] = (uint8_t)v;
}

static uint16_t get16(uint8_t at)
{
    return (uint16_t)((packet[at] << 8) | packet[at + 1]);
}

static void build(uint16_t sequence, uint8_t seed)
{
    put16(0, 0x0800 | APID);
    put16(2, 0xC000 | (sequence & 0x3FFF));
    put16(4, PAYLOAD + 2 - 1);

    for (uint8_t i = 0; i < PAYLOAD; i++) {
        packet[6 + i] = (uint8_t)(i * 5 + seed);
    }

    put16(6 + PAYLOAD, crc16(packet, 6 + PAYLOAD));
}

static uint16_t accept(uint16_t sequence)
{
    if (crc16(packet, SIZE) != 0) {
        return 0;
    }

    if (packet[0] >> 5 != 0 || (get16(0) & 0x7FF) != APID) {
        return 0;
    }

    if ((get16(2) & 0x3FFF) != (sequence & 0x3FFF) || get16(4) != PAYLOAD + 1) {
        return 0;
    }

    return get16(6 + PAYLOAD);
}

uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        build((uint16_t)r, (uint8_t)sum);
        sum = sum * 31 + accept((uint16_t)r);
    }

    return sum;
}
