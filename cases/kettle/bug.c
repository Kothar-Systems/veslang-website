#include <stdint.h>
#include <stdio.h>

static volatile uint32_t sensor;

int main(void)
{
    puts("heater on");
    while (!(sensor & 1)) {
    }
    puts("heater off");
    return 0;
}
