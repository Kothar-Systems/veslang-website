# Memory
> Static values, pools, one bounded allocator, things that must be given back, and raw addresses.

Ves has no heap. Memory is the stack, static values, fixed pools and one allocator with a size you set. The build adds them up, so it knows the most memory the program can use.

## What goes wrong in C

One early `return` in C and the light stays on.

```case watch
```

## Pools

A pool holds a fixed number of items.

```ves
type Frame: dma [u8; 64] $ {
    region sram
}

reactor Buffers {
    var frames: Pool<Frame, 8> = Pool()

    on every 10ms {
        when Pool::get(frames) {
            Some(frame) -> Pool::give(frames, frame)
            Nothing -> Log::warn("no frame")
        }
    }
}
```

`Pool::get` gives a `Maybe<Frame>`, so an empty pool is a row the program must answer. Keep a frame and forget to give it back, and the build stops where the path ends:

```ves stop=V0701:10
type Frame: dma [u8; 64] $ {
    region sram
}

reactor Buffers {
    var frames: Pool<Frame, 8> = Pool()

    on every 10ms {
        when Pool::get(frames) {
            Some(frame) -> Log::info("got a frame")
            Nothing -> Log::warn("no frame")
        }
    }
}
```

## Values that must be given back

Frames, devices, pins and DMA channels are linear. They can't be copied. Each path through the code must hand them on or give them back.

Your own types can be linear, with a function that runs when a path ends still holding one. A chip select line is the usual case: it goes low before a transfer and must go high after it, whatever happens between.

```ves mark=4,5,19
type Selected: record {
    chip_select: Pin
} $ {
    linear
    release deselect
}

select(take chip_select: Pin) = Selected {
    GPIO::low(chip_select)
    Selected { chip_select = chip_select }
}

deselect(take selected: Selected) = Pin {
    GPIO::high(selected.chip_select)
    selected.chip_select
}

read_sensor(change bus: SPI, change chip_select: Pin) = u16 {
    selected = select(chip_select)
    SPI::transfer(bus, 0x8F)
}
```

At the end of `read_sensor` the build calls `deselect(selected)` and puts the pin back in `chip_select`. The report lists every call it adds.

## The allocator

Some sizes are known only at run time, such as the buffers of a TLS session. They come from the one allocator that `build.ves` declares.

```ves
open_session(change store: Allocator, size: usize) = Maybe<Region> -> Allocator::get(store, size)

close_session(change store: Allocator, take space: Region) = none -> Allocator::give(store, space)
```

Running out is a `Nothing` row. The region it gives is linear, so it must go back on every path.

## Stacks

A stack is carved from a region. The build checks that what runs on it fits.

```ves
worker_stack: Stack = Stack::carve(sram, 2KiB)

run_worker(change core: Core, stack: Stack) = none -> CPU::on_stack(core, stack, worker)

worker() = none {
    Log::info("worker running")
} $ {
    stack 1536
}
```

## Raw memory

An address has the type `addr`. It has no type of what it points at, and you do no arithmetic on it. `ref x` gives the address of a value or a field.

Raw memory is read through a region that the function was handed, and what comes back is [untrusted](outside-data.html).

```ves
type ImageHeader: layout {
    magic: u32 at byte 0
    size: u32 at byte 4
    version: u16 at byte 8
    checksum: u32 at byte 12
}

application: addr = 0x0800_8000

start_application(change core: Core, flash: Region) = never {
    when ImageHeader::view(Memory::read_bytes(flash, application, ImageHeader::size)) {
        Ok(_) -> Boot::jump(core, application)
        Bad(_) -> Boot::halt(core)
    }
}
```

An address outside every region in `build.ves` and every device of the chip stops the build with [V0906](errors.html#V0906).

## Virtual memory

Page table entries are layouts. Mapping gives a region for the new window, so code can't use a virtual address that was never mapped.

```ves
type PageEntry: layout {
    present: bool at bit 0
    writable: bool at bit 1
    user: bool at bit 2
    frame: u64 at bit 12 width 40
    no_execute: bool at bit 63
}

type PageTable: [PageEntry; 512] $ {
    align 4096
}
```
