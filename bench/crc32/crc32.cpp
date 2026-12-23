#include <stdint.h>

struct Table {
    uint32_t entry[16];

    constexpr Table() : entry{}
    {
        for (uint32_t i = 0; i < 16; i++) {
            uint32_t v = i;

            for (int k = 0; k < 4; k++) {
                v = v & 1 ? v >> 1 ^ 0xEDB88320 : v >> 1;
            }

            entry[i] = v;
        }
    }
};

static constexpr Table table;

template <uint16_t N>
static uint32_t crc32(const uint8_t (&data)[N])
{
    uint32_t crc = 0xFFFFFFFF;

    for (uint8_t byte : data) {
        crc ^= byte;
        crc = crc >> 4 ^ table.entry[crc & 15];
        crc = crc >> 4 ^ table.entry[crc & 15];
    }

    return ~crc;
}

static uint8_t data[256];

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t crc = 0;
    uint8_t next = 3;

    for (uint8_t &byte : data) {
        byte = next;
        next += 7;
    }

    for (uint32_t r = 0; r < reps; r++) {
        data[0] = static_cast<uint8_t>(crc);
        crc = crc32(data);
    }

    return crc;
}
