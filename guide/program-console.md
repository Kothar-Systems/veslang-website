# A serial receiver by DMA
> Take a steady stream into a ring with no interrupt for each byte.

This program receives a stream that never stops, such as a GPS or a telemetry link, on the console UART of the board. DMA writes each byte into a ring of 32, and a reaction runs each time 16 more have come. The processor does nothing for a single byte.

It waits for those 16. Someone who types two letters gets no answer, so a prompt needs the interrupt version from [A first program](first-program.html#echo).

## The device

```ves file=console.ves lines=1-8 title=src/main.ves
```

`start_usart` takes the UART in `Off` and gives it back in `On`. The rule `baud > 0` tells the build that the division is safe.

## The ring

```ves file=console.ves lines=10-16 title=src/main.ves
```

`dma` aligns the ring to the cache line, and `region sram` puts it in memory that DMA can reach. `zeroed` keeps 32 zero bytes out of flash.

## The reactor

```ves file=console.ves lines=18-37 title=src/main.ves
```

`DMA::circular` gives a token that the reactor keeps as state. Each reaction gets one half of the ring as a view and sends its bytes on the `bytes` port. They stay `untrusted`, so whatever receives them must check them before using one as an index or a size.

A half is 16 bytes because a port holds 16 values. A ring of 64 would send 32 at once, and the 17th is a [fault](reactors.html#ports).

`DMA::left(receive)` says how many bytes the ring still has to go before it starts again.

Another reactor connects to the port:

```ves
reactor Parser {
    var seen: u32 = 0
    input bytes: untrusted u8

    on input bytes(byte) {
        seen = seen +% 1
    }
}

connect Receiver.bytes -> Parser.bytes
```
