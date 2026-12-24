#include <stdint.h>

struct CrcTable {
    uint32_t entries[16];

    constexpr CrcTable() : entries{}
    {
        for (uint32_t i = 0; i < 16; i++) {
            uint32_t entry = i;

            for (int bit = 0; bit < 4; bit++) {
                entry = entry & 1 ? entry >> 1 ^ 0xEDB88320 : entry >> 1;
            }

            entries[i] = entry;
        }
    }
};

static constexpr CrcTable table;

template <uint16_t Size>
static uint32_t compute_crc32(const uint8_t (&bytes)[Size])
{
    uint32_t crc = 0xFFFFFFFF;

    for (uint8_t byte : bytes) {
        crc ^= byte;
        crc = crc >> 4 ^ table.entries[crc & 15];
        crc = crc >> 4 ^ table.entries[crc & 15];
    }

    return ~crc;
}

static uint8_t data[256];

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t crc = 0;
    uint8_t next = 3;

    for (uint8_t &byte : data) {
        byte = next;
        next += 7;
    }

    for (uint32_t round = 0; round < rounds; round++) {
        data[0] = static_cast<uint8_t>(crc);
        crc = compute_crc32(data);
    }

    return crc;
}
