#include <stdint.h>
#include <stdio.h>

struct frame {
    uint8_t bytes[4];
    uint8_t mode;
};

int main(void)
{
    struct frame f = { { 0, 0, 0, 0 }, 7 };
    volatile unsigned i = 4;

    f.bytes[i] = 0;
    printf("%u\n", f.mode);
    return 0;
}
