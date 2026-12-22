#include <stdint.h>
#include <stdio.h>

static int32_t ticks;

static void every_10ms(void)
{
    ticks++;
}

int main(void)
{
    uint64_t calls = 0;

    while (ticks >= 0) {
        every_10ms();
        calls++;
    }
    printf("day %d: ticks is %d\n", (int)(calls / 8640000), ticks);
    return 0;
}
