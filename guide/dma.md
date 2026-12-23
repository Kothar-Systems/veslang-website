# DMA
> A transfer that owns its buffer, a ring that never stops, and two transfers at once.

DMA moves data between a peripheral and memory while the processor does something else. In C nothing stops the program from touching the buffer during the transfer. In Ves the transfer holds the buffer, and a program that touches it early doesn't build.

## What goes wrong in C

This C reads the last byte before DMA has written it.

```case chip
```

## One transfer

```ves mark=6,9,10
type Frame: dma [u8; 64] $ {
    region sram
}

fill(change channel: DMAChannel, usart: USART in On, take frame: Frame) = Frame {
    token = DMA::start(channel, frame, ref usart.data, 5)

    when wait token within 10_000 cycles {
        Done(bytes) -> bytes
        Late -> DMA::abort(token)
    }
}
```

At 115,200 baud a byte takes 87 µs, so these 5 need 6,944 cycles at 16 MHz. `dma [u8; 64]` is a buffer that DMA may write, aligned to the cache line. It has to lie in a region that DMA reaches, or the build stops with [V1005](errors.html#V1005).

`ref usart.data` is the address of the register that DMA reads. `DMA::start` moves `frame` into a token. From that line the name `frame` is gone. Two things give the buffer back: a `wait` that ends in `Done`, or `DMA::abort`. The STM32F405 has no data cache, and we haven't written the cache cleaning for chips that do.

Reading the buffer while the token holds it stops the build:

```ves stop=V1001:7
type Frame: dma [u8; 64] $ {
    region sram
}

fill(change channel: DMAChannel, usart: USART in On, take frame: Frame) = Frame {
    token = DMA::start(channel, frame, ref usart.data, 5)
    head: u8 = frame[0]

    when wait token within 10_000 cycles {
        Done(bytes) -> bytes
        Late -> DMA::abort(token)
    }
}
```

## Circular transfers

`DMA::circular` fills a buffer over and over. Each time one half is full, a reaction runs with that half while DMA fills the other.

```ves title=src/main.ves mark=27,30,34
start_usart(take usart: USART in Off, clock: Clock) = USART in On {
    usart.baud = clamp(Clock::hertz(clock) / 115_200, u16)
    usart.control.receive = true
    usart.control.enable = true

    usart
}

type Ring: dma [u8; 32] $ {
    region sram
}

stream_ring: Ring $ {
    zeroed
}

reactor Receiver {
    owns usart: USART = Board::console
    owns clock: Clock = apb1_clock
    owns channel: DMAChannel = dma1_stream1
    owns ring: Ring = stream_ring
    var receive: DMAToken<Ring>
    output bytes: untrusted u8

    on start {
        usart = start_usart(usart, clock)
        receive = DMA::circular(channel, ring, ref usart.data)
    }

    on dma half receive(lower) {
        each(lower, (byte) -> send(bytes, byte))
    }

    on dma full receive(upper) {
        each(upper, (byte) -> send(bytes, byte))
    }
}
```

`lower` is a view of the first half, lent for that one reaction. `receive` holds the token as state, so the ring stays with DMA for as long as the reactor runs. `DMA::left(receive)` says how many items are still to come before the ring starts again.

This suits a steady stream, such as a GPS. Nothing runs until half the ring, 16 bytes, has come, so it doesn't suit a person typing. [A serial receiver by DMA](program-console.html) is a whole program with it. Each stream of the chip serves only some devices, and one with no wire to yours stops the build with [V1004](errors.html#V1004).

## Sending and receiving at once

A reactor can keep one transfer for each direction. Every 10 ms the two buffers here change places, so the first 16 bytes that came in go out next. It sends all 16 each time, also when fewer came:

```ves title=src/main.ves
type Page: dma [u8; 16] $ {
    region sram
}

sent_memory: Page $ {
    zeroed
}

got_memory: Page $ {
    zeroed
}

reactor Talker {
    owns port: USART = Board::console
    owns clock: Clock = apb1_clock
    owns out: DMAChannel = dma1_stream3
    owns back: DMAChannel = dma1_stream1
    owns sent: Page = sent_memory
    owns got: Page = got_memory
    var sending: DMAToken<Page>
    var receiving: DMAToken<Page>

    on start {
        port = UART::start(port, clock, 115_200)
        receiving = DMA::start(back, got, ref port.data, 16)
        sending = DMA::send(out, sent, ref port.data, 16)
    }

    on every 10ms {
        came = DMA::abort(receiving)
        gone = DMA::abort(sending)
        receiving = DMA::start(back, gone, ref port.data, 16)
        sending = DMA::send(out, came, ref port.data, 16)
    }
}
```

Each `var` keeps the channel that `on start` gave it. A reaction that leaves the transfer on `back` in `sending` stops the build with [V1001](errors.html#V1001).

## Buffers from a pool

A receiver often needs several buffers in flight. A [pool](memory.html#pools) hands them out, and `DMA::abort` makes sure one comes back when a transfer runs late.

```ves
type Frame: dma [u8; 64] $ {
    region sram
}

first_byte(
    change channel: DMAChannel,
    change frames: Pool<Frame, 8>,
    usart: USART in On,
    take frame: Frame,
) = Maybe<u8> {
    token = DMA::start(channel, frame, ref usart.data, 5)

    when wait token within 10_000 cycles {
        Done(bytes) -> {
            first = validate(bytes[0])
            Pool::give(frames, bytes)
            Some(first)
        }
        Late -> {
            Pool::give(frames, DMA::abort(token))
            Nothing
        }
    }
}
```

The registers of the DMA controller belong to the `DMA` module. A program that writes one stops the build with [V1002](errors.html#V1002), also through a `layout` placed at the controller's address.

## Tests

Transfers have run in our own simulator of the Pico 2. QEMU has no DMA for the STM32F405, so nobody has seen a transfer there yet, and none has run on a physical chip.
