#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pairs.h"

static uint32_t read_bits(float value)
{
    uint32_t bits;

    memcpy(&bits, &value, sizeof bits);

    return bits;
}

int main(void)
{
    static volatile uint32_t last_bits;
    uint64_t state = FIRST_STATE;

    for (int i = 0; i < COUNT; i++) {
        float up = make_next_number(&state);
        float across = make_next_number(&state);
        uint32_t bits = CALLS ? read_bits(atan2f(up, across)) : read_bits(up) ^ read_bits(across);

        last_bits = bits;
#ifdef SHOW
        printf("%lu\n", (unsigned long)bits);
#endif
    }

    fflush(stdout);
    _Exit(0);
}
