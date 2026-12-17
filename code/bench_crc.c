#include <stdint.h>
#include <stdio.h>

#define N 1048576

static uint8_t data[N];

static uint32_t crc32(uint64_t n)
{
    uint32_t crc = 0xFFFFFFFF;

    for (uint64_t i = 0; i < n; i++) {
        crc = crc ^ data[i];
        for (uint32_t k = 0; k < 8; k++) {
            if ((crc & 1) == 1) {
                crc = (crc >> 1) ^ 0xEDB88320;
            } else {
                crc = crc >> 1;
            }
        }
    }
    return crc ^ 0xFFFFFFFF;
}

int main(void)
{
    uint64_t seed = 1;
    uint64_t sum = 0;

    for (uint64_t i = 0; i < N; i++) {
        seed = (seed * 1103515245 + 12345) % 2147483648;
        data[i] = (uint8_t)(seed / 65536 % 256);
    }
    for (uint32_t round = 0; round < 8; round++) {
        data[0] = (uint8_t)round;
        sum += crc32(N);
    }
    printf("%llu\n", (unsigned long long)sum);
    return 0;
}
