#include <stdint.h>
#include <stdio.h>

static volatile uint32_t sensor;

int main(void)
{
    puts("thruster on");

    while (!(sensor & 1)) {
    }

    puts("thruster off");

    return 0;
}
