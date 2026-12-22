volatile uint32_t hits;

void USART2_IRQHandler(void)
{
    hits++;
}

void every_second(void)
{
    report(hits);
    hits = 0;
}
