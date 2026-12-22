start_receive(DMA1_Stream1, frame, 64);
if (frame[0] == 0x7E) {
    handle(frame);
}
