#include <stdio.h>

struct firing {
    double impulse;
};

/* newton seconds */
static double total;

void add_firing(const struct firing *file)
{
    total += file->impulse;
}

int main(void)
{
    struct firing file = { 100.0 };

    add_firing(&file);
    printf("counted  %.1f\n", total);
    printf("happened %.1f\n", file.impulse * 4.448);

    return 0;
}
