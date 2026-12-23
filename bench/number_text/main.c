#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "inputs.h"

static char text[64];

static int is_chosen(int job)
{
    return JOB == job || JOB == 7;
}

static uint64_t run_chosen_jobs(int place)
{
    uint64_t bits = 0;
    float single;
    double wide;

    if (is_chosen(1)) {
        memcpy(&single, &singles[place], sizeof single);
        snprintf(text, sizeof text, "%.9g", (double)single);
    }

    if (is_chosen(2)) {
        memcpy(&wide, &doubles[place], sizeof wide);
        snprintf(text, sizeof text, "%.17g", wide);
    }

    if (is_chosen(3)) {
        snprintf(text, sizeof text, "%llu", (unsigned long long)wholes[place]);
    }

    if (is_chosen(4)) {
        single = strtof(single_texts[place], NULL);
        memcpy(&bits, &single, sizeof single);
    }

    if (is_chosen(5)) {
        wide = strtod(double_texts[place], NULL);
        memcpy(&bits, &wide, sizeof wide);
    }

    if (is_chosen(6)) {
        bits += strtoull(whole_texts[place], NULL, 10);
    }

    return bits;
}

int main(void)
{
    static volatile uint64_t last_bits;

    for (int i = 0; i < COUNT; i++) {
        last_bits = run_chosen_jobs(i);
        __asm__ volatile("" : : "r"(text) : "memory");

#ifdef SHOW
        if (JOB > 3) {
            snprintf(text, sizeof text, "%llu", (unsigned long long)last_bits);
        }

        strcat(text, "\n");
        write(1, text, strlen(text));
#endif
    }

    _Exit(0);
}
