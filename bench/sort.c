#include <stdint.h>
#include <stdio.h>

#define N 30000

static uint32_t data[N];

int main(void)
{
    uint64_t seed = 1;

    for (uint64_t i = 0; i < N; i++) {
        seed = (seed * 1103515245 + 12345) % 2147483648;
        data[i] = (uint32_t)(seed / 65536);
    }
    for (uint64_t i = 1; i < N; i++) {
        uint32_t x = data[i];
        uint64_t j = i;

        while (j > 0 && data[j - 1] > x) {
            data[j] = data[j - 1];
            j--;
        }
        data[j] = x;
    }
    printf("%u %u %u\n", data[0], data[N / 2], data[N - 1]);
    return 0;
}
