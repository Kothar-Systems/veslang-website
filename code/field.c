#include <stdint.h>
#include <stdio.h>

#define TXCTRL_TXCNT(n) ((uint32_t)(n) << 16)

int main(void)
{
    uint32_t txctrl = 0;

    txctrl |= TXCTRL_TXCNT(9);
    printf("0x%08x\n", txctrl);
    return 0;
}
