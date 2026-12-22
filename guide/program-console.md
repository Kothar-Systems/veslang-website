# A serial console by DMA
> Receive bytes into a ring with no interrupt for each byte.

This program receives from the console UART of the board. DMA writes each byte into a ring of 64, and a reaction runs each time half the ring is full. The processor does nothing for a single byte.

## The device

```ves file=console.ves lines=1-8 title=src/main.ves
```

`start_usart` takes the UART in `Off` and gives it back in `On`. The rule `baud > 0` lets the build prove that the division is safe.

## The ring

```ves file=console.ves lines=10-16 title=src/main.ves
```

`dma` aligns the ring to the cache line, and `region sram` puts it in memory that DMA can reach. `zeroed` keeps 64 zero bytes out of flash.

## The reactor

```ves file=console.ves lines=18-37 title=src/main.ves
```

`DMA::circular` gives a token that the reactor keeps as state. Each reaction gets one half of the ring as a view and sends its bytes on the `bytes` port. They stay `untrusted`, so whatever receives them must check them before using one as an index or a size.

Another reactor connects to the port:

```ves
connect Console.bytes -> Parser.bytes
```
