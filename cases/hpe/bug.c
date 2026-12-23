#include <stdint.h>
#include <stdio.h>

static int16_t hours;

void count_hour(void)
{
    hours++;
}

int main(void)
{
    for (int i = 0; i < 32768; i++) {
        count_hour();
    }

    printf("hours: %d\n", hours);

    return 0;
}
