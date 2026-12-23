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
    unsigned long answer_bits;
    long lines = 0;
    long wrong = 0;
    long wrong_here = 0;
    mpfr_t exact_up;
    mpfr_t exact_across;
    mpfr_t exact_angle;

    mpfr_inits2(24, exact_up, exact_across, exact_angle, (mpfr_ptr)0);

    while (scanf("%lu", &answer_bits) == 1) {
        float up = make_next_number(&state);
        float across = make_next_number(&state);
        float nearest;
        float answer;
        float answer_here = atan2f(up, across);
        uint32_t bits = (uint32_t)answer_bits;

        mpfr_set_flt(exact_up, up, MPFR_RNDN);
        mpfr_set_flt(exact_across, across, MPFR_RNDN);
        mpfr_atan2(exact_angle, exact_up, exact_across, MPFR_RNDN);
        nearest = mpfr_get_flt(exact_angle, MPFR_RNDN);

        memcpy(&answer, &bits, sizeof answer);
        wrong += answer != nearest;
        wrong_here += answer_here != nearest;
        lines++;
    }

    printf("%ld %ld %ld\n", lines, wrong, wrong_here);

    return 0;
}
