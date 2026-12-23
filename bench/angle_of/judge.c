#include <math.h>
#include <mpfr.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "pairs.h"

/* Reads one answer a line and counts those that are not the f32 nearest to the angle. */
int main(void)
{
    uint64_t state = FIRST_STATE;
    unsigned long given;
    long lines = 0, wrong = 0, wrong_here = 0;
    mpfr_t one, two, angle;

    mpfr_inits2(24, one, two, angle, (mpfr_ptr)0);

    while (scanf("%lu", &given) == 1) {
        float up = next_number(&state);
        float across = next_number(&state);
        float right, answer, here = atan2f(up, across);
        uint32_t bits = (uint32_t)given;

        mpfr_set_flt(one, up, MPFR_RNDN);
        mpfr_set_flt(two, across, MPFR_RNDN);
        mpfr_atan2(angle, one, two, MPFR_RNDN);
        right = mpfr_get_flt(angle, MPFR_RNDN);
        memcpy(&answer, &bits, sizeof answer);
        wrong += answer != right;
        wrong_here += here != right;
        lines++;
    }

    printf("%ld %ld %ld\n", lines, wrong, wrong_here);

    return 0;
}
