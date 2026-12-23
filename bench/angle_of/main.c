#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pairs.h"

static uint32_t bits_of(float value)
{
    uint32_t bits;

    memcpy(&bits, &value, sizeof bits);

    return bits;
}

int main(void)
{
    static volatile uint32_t sink;
    uint64_t state = FIRST_STATE;

    for (int i = 0; i < COUNT; i++) {
        float up = next_number(&state);
        float across = next_number(&state);
        uint32_t bits = CALLS ? bits_of(atan2f(up, across)) : bits_of(up) ^ bits_of(across);

        sink = bits;
#ifdef SHOW
        printf("%lu\n", (unsigned long)bits);
#endif
    }

    fflush(stdout);
    _Exit(0);
}
