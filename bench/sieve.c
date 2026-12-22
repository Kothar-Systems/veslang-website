#include <stdint.h>
#include <stdio.h>

#define N 20000000

static uint8_t flags[N];

int main(void)
{
    uint32_t count = 0;

    for (uint64_t i = 2; i < N; i++) {
        if (flags[i] == 0) {
            count++;
            for (uint64_t j = i * 2; j < N; j += i) {
                flags[j] = 1;
            }
        }
    }
    printf("%u\n", count);
    return 0;
}
