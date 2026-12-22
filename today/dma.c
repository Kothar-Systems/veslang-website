#include "usart.h"

static uint8_t frame[64];

uint8_t receive(void)
{
    start_receive(DMA1_Stream1, frame, 64);
    uint8_t last = frame[63];

    while (!transfer_done(DMA1_Stream1)) {
    }
    return last;
}
