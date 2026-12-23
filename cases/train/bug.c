#include <stdint.h>
#include <stdio.h>

static uint8_t axles;

void count_axle(void)
{
    axles++;
}

int main(void)
{
    for (int i = 1; i <= 256; i++) {
        count_axle();
    }

    printf("axles: %d\n", axles);
    printf("%s\n", axles == 0 ? "line clear" : "line busy");

    return 0;
}
