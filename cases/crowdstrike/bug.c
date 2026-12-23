#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

struct rule {
    uint8_t field;
    char first;
};

static int matches_rule(const char **inputs, struct rule rule)
{
    return inputs[rule.field][0] == rule.first;
}

int main(void)
{
    const char **inputs = calloc(20, sizeof *inputs);
    volatile struct rule downloaded = { .field = 20, .first = 'x' };

    for (int i = 0; i < 20; i++) {
        inputs[i] = "input";
    }

    printf("match: %d\n", matches_rule(inputs, downloaded));

    return 0;
}
