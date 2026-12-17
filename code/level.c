#include <stdint.h>
#include <stdio.h>

static uint8_t raise(uint8_t level)
{
    return level + 10;
}

int main(void)
{
    printf("%u\n", raise(250));
    return 0;
}
