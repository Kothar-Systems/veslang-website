#include <stdint.h>
#include <stdio.h>

static uint32_t steps(uint64_t start)
{
    uint64_t n = start;
    uint32_t count = 0;

    while (n != 1) {
        if (n % 2 == 0) {
            n = n / 2;
        } else {
            n = 3 * n + 1;
        }
        count++;
    }
    return count;
}

int main(void)
{
    uint32_t best = 0;
    uint64_t at = 0;

    for (uint64_t i = 1; i < 1000000; i++) {
        uint32_t s = steps(i);
        if (s > best) {
            best = s;
            at = i;
        }
    }
    printf("%llu %u\n", (unsigned long long)at, best);
    return 0;
}
