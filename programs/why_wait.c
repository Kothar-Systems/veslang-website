while (!(USART1->SR & USART_SR_RXNE)) {
}
byte = USART1->DR;
