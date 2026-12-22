# DMA
> A transfer that owns its buffer, and a ring that never stops.

DMA moves data between a peripheral and memory while the processor does something else. In C nothing stops the program from touching the buffer during the transfer, and the cache may hold an old copy of it afterwards. In Ves the transfer holds the buffer, so neither can happen.

## One transfer

```ves mark=6,8,9
type Frame: dma [u8; 64] $ {
    region sram
}

fill(change channel: DmaChannel, usart: Usart in On, take frame: Frame) = Frame {
    token = Dma::start(channel, frame, ref usart.data, 5)
    when wait token within 2000 cycles {
        Done(bytes) -> bytes
        Late -> Dma::abort(token)
    }
}
```

`dma [u8; 64]` is a buffer that DMA may write, aligned to the cache line.

`Dma::start` moves `frame` into a token. From that line the name `frame` is gone. Two things give the buffer back: a `wait` that ends in `Done`, or `Dma::abort`. The cache is cleaned at the start and invalidated at the end.

Reading the buffer while the token holds it stops the build:

```ves stop=V1001:7
type Frame: dma [u8; 64] $ {
    region sram
}

fill(change channel: DmaChannel, usart: Usart in On, take frame: Frame) = Frame {
    token = Dma::start(channel, frame, ref usart.data, 5)
    head: u8 = frame[0]
    when wait token within 2000 cycles {
        Done(bytes) -> bytes
        Late -> Dma::abort(token)
    }
}
```

## A ring that never stops

`Dma::circular` fills a buffer over and over. Each time one half is full, a reaction runs with that half while DMA fills the other.

```ves title=src/main.ves mark=19,22,26
type Ring: dma [u8; 64] $ {
    region sram
}

console_ring: Ring $ {
    zeroed
}

reactor Console {
    owns usart: Usart = Board::console
    owns clock: Clock = apb1_clock
    owns channel: DmaChannel = dma1_stream1
    owns ring: Ring = console_ring
    var receive: DmaToken
    output bytes: untrusted u8

    on start {
        usart = start_usart(usart, clock)
        receive = Dma::circular(channel, ring, ref usart.data)
    }

    on dma half receive(lower) {
        each(lower, (byte) -> send(bytes, byte))
    }

    on dma full receive(upper) {
        each(upper, (byte) -> send(bytes, byte))
    }
}
```

`lower` is a view of the first half, lent for that one reaction. `receive` holds the token as state, so the ring stays with DMA for as long as the reactor runs.

## Buffers from a pool

A receiver often needs several buffers in flight. A [pool](memory.html#pools) hands them out, and `Dma::abort` makes sure one comes back when a transfer runs late.

```ves
collect_packet(
    change channel: DmaChannel,
    change frames: Pool<Frame, 8>,
    usart: Usart in On,
    take frame: Frame,
) = Maybe<Packet> {
    token = Dma::start(channel, frame, ref usart.data, 5)
    when wait token within 2000 cycles {
        Done(bytes) -> keep_valid(frames, bytes)
        Late -> drop_frame(frames, Dma::abort(token))
    }
}
```

The registers of the DMA controller belong to the `Dma` module. A program that writes one stops the build with [V1002](errors.html#V1002).
