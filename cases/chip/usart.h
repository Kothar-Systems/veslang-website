#include <stdbool.h>
#include <stdint.h>

typedef struct {
    volatile uint32_t control;
} DMA_Stream_TypeDef;

#define DMA2_Stream5 ((DMA_Stream_TypeDef *)0x40026488)

void start_receive(DMA_Stream_TypeDef *stream, uint8_t *target, uint16_t count);
bool is_transfer_done(DMA_Stream_TypeDef *stream);
uint8_t receive_byte(void);
