#include <stdint.h>
#include <stdio.h>

static uint8_t class3;

static int position_is_checked(void)
{
    class3++;

    return class3 != 0;
}

int main(void)
{
    for (int pass = 1; pass <= 600; pass++) {
        if (!position_is_checked()) {
            printf("pass %d: check skipped\n", pass);
        }
    }

    return 0;
}
