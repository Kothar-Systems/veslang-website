#include "stm32f405xx.h"

uint32_t stamps[8];

int main(void)
{
    RCC->AHB1ENR |= RCC_AHB1ENR_DMA1EN;
    RCC->APB1ENR |= RCC_APB1ENR_TIM2EN | RCC_APB1ENR_TIM5EN;

    TIM5->ARR = 999;
    TIM5->DIER |= TIM_DIER_UDE;

    DMA1_Stream0->PAR = (uint32_t)&TIM2->CNT;
    DMA1_Stream0->M0AR = (uint32_t)stamps;
    DMA1_Stream0->NDTR = 8;
    DMA1_Stream0->CR = (6u << DMA_SxCR_CHSEL_Pos)
                     | DMA_SxCR_MSIZE_1
                     | DMA_SxCR_PSIZE_1
                     | DMA_SxCR_MINC;
    DMA1_Stream0->CR |= DMA_SxCR_EN;

    TIM2->CR1 |= TIM_CR1_CEN;
    TIM5->CR1 |= TIM_CR1_CEN;

    while (DMA1_Stream0->NDTR != 0) {
    }
    for (;;) {
    }
}
