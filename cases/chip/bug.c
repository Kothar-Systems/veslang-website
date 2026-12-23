#include "usart.h"

static uint8_t frame[64];

uint8_t receive(void)
{
    start_receive(DMA2_Stream5, frame, 64);
    uint8_t last = frame[63];

    while (!transfer_done(DMA2_Stream5)) {
    }

    return last;
}
