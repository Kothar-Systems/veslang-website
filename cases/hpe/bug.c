#include <stdint.h>
#include <stdio.h>

static int16_t hours;

void an_hour_passed(void)
{
    hours++;
}

int main(void)
{
    for (int i = 0; i < 32768; i++) {
        an_hour_passed();
    }

    printf("hours: %d\n", hours);

    return 0;
}
