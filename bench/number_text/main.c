#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "inputs.h"

static char text[64];

static int runs(int job)
{
    return JOB == job || JOB == 7;
}

static uint64_t call(int i)
{
    uint64_t found = 0;
    float single;
    double wide;

    if (runs(1)) {
        memcpy(&single, &singles[i], sizeof single);
        snprintf(text, sizeof text, "%.9g", (double)single);
    }

    if (runs(2)) {
        memcpy(&wide, &doubles[i], sizeof wide);
        snprintf(text, sizeof text, "%.17g", wide);
    }

    if (runs(3))
        snprintf(text, sizeof text, "%llu", (unsigned long long)wholes[i]);
    if (runs(4)) {
        single = strtof(single_texts[i], NULL);
        memcpy(&found, &single, sizeof single);
    }

    if (runs(5)) {
        wide = strtod(double_texts[i], NULL);
        memcpy(&found, &wide, sizeof wide);
    }

    if (runs(6))
        found += strtoull(whole_texts[i], NULL, 10);
    return found;
}

int main(void)
{
    static volatile uint64_t sink;

    for (int i = 0; i < COUNT; i++) {
        sink = call(i);
        __asm__ volatile("" : : "r"(text) : "memory");
#ifdef SHOW
        if (JOB > 3)
            snprintf(text, sizeof text, "%llu", (unsigned long long)sink);
        strcat(text, "\n");
        write(1, text, strlen(text));
#endif
    }

    _Exit(0);
}
