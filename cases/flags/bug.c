#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

bool ready(uint8_t flags)
{
    return flags & 0x80 != 0;
}

int main(void)
{
    printf("ready: %s\n", ready(0x80) ? "yes" : "no");

    return 0;
}
