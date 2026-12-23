#include <stdint.h>
#include <stdio.h>

static int32_t ticks;

void count_tick_every_10ms(void)
{
    ticks++;
}

int main(void)
{
    const uint32_t calls = 2147483648u;

    for (uint32_t call = 0; call < calls; call++) {
        count_tick_every_10ms();
    }

    printf("day %u: ticks is %d\n", calls / 8640000u, ticks);

    return 0;
}
