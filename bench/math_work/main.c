#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

__attribute__((noinline)) static float one(float x)
{
    return CALL;
}

int main(void)
{
    uint32_t state = 5150137, total = 0;

    for (uint32_t i = 0; i < COUNT; i++) {
        uint32_t bits;
        float value;

        state = state * 1664525u + 1013904223u;
        bits = LOW + (uint32_t)(((uint64_t)(HIGH - LOW) * state) >> 32);
        bits |= SIGNS ? state << 31 : 0;
        memcpy(&value, &bits, sizeof value);
        value = one(value);
        memcpy(&bits, &value, sizeof bits);
        total ^= bits;
    }

    printf("%lu\n", (unsigned long)total);

    return 0;
}
