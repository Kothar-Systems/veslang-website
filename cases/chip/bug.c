#include "usart.h"

static uint8_t frame[64];

uint8_t receive_byte(void)
{
    start_receive(DMA2_Stream5, frame, 64);
    uint8_t last_byte = frame[63];

    while (!is_transfer_done(DMA2_Stream5)) {
    }

    return last_byte;
}
