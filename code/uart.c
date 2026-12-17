#include <stdint.h>

#define UART0_TXDATA (*(volatile uint32_t *)0x10013000)
#define UART0_TXCTRL (*(volatile uint32_t *)0x10013008)
#define TXDATA_FULL (1u << 31)
#define TXCTRL_TXEN (1u << 0)

static void send(uint8_t b)
{
    while (UART0_TXDATA & TXDATA_FULL) {
    }
    UART0_TXDATA = b;
}

int main(void)
{
    const char *s = "hello from the uart\n";

    UART0_TXCTRL |= TXCTRL_TXEN;
    while (*s) {
        send((uint8_t)*s);
        s++;
    }
    for (;;) {
    }
}
