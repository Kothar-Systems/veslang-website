#include <stdint.h>

static const uint32_t table[16] = {
    0x00000000, 0x1DB71064, 0x3B6E20C8, 0x26D930AC, 0x76DC4190, 0x6B6B51F4, 0x4DB26158, 0x5005713C,
    0xEDB88320, 0xF00F9344, 0xD6D6A3E8, 0xCB61B38C, 0x9B64C2B0, 0x86D3D2D4, 0xA00AE278, 0xBDBDF21C,
};

static uint8_t data[256];

static uint32_t crc32(const uint8_t *p, uint16_t n)
{
    uint32_t crc = 0xFFFFFFFF;

    for (uint16_t i = 0; i < n; i++) {
        crc ^= p[i];
        crc = (crc >> 4) ^ table[crc & 15];
        crc = (crc >> 4) ^ table[crc & 15];
    }

    return ~crc;
}

uint32_t bench(uint32_t reps)
{
    uint32_t crc = 0;

    for (uint16_t i = 0; i < 256; i++) {
        data[i] = (uint8_t)(i * 7 + 3);
    }

    for (uint32_t r = 0; r < reps; r++) {
        data[0] = (uint8_t)crc;
        crc = crc32(data, 256);
    }

    return crc;
}
