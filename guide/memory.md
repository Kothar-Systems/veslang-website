# Memory
> Static values, pools, one bounded allocator, things that must be given back, and raw addresses.

Memory is the stack, static values, fixed pools and one allocator whose size you set. No function takes from it unless the allocator is one of its parameters. `ves report` adds up the flash, the RAM and the worst stack, and it says `unknown` for a stack it can't work out.

## What goes wrong in C

One early `return` in C and the light stays on.

```case watch
```

## Pools

A pool holds a fixed number of buffers for [DMA](dma.html).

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

Your own types can be linear, with a function that runs when a path ends still holding one. A chip select line is the usual case: it goes low before a transfer and must go high after it, on every path the code can take.

```ves mark=4,5,21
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

A fault runs no release function. The build sets each output pin of the reactor to the level it had at boot, or to its `fault` level, as [When a reaction faults](reactors.html#when-a-reaction-faults) says.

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

This loader checks an image in flash before it starts it. The header holds a magic number, the size and a checksum, and the image follows 512 bytes later.

```ves title=src/main.ves
type ImageHeader: layout {
    magic: u32 at byte 0
    size: u32 at byte 4
    version: u32 at byte 8
    checksum: u32 at byte 12
}

type ImageSize: usize ? 64..0x3_0000

magic_word: u32 = 0x5645_5331
header_place: addr = 0x0800_8000
image_place: addr = 0x0800_8200

image_sum(bytes: untrusted [u8; ..0x3_0000]) = untrusted u32 {
    rest = for byte in bytes, reduce total: untrusted u32 = 0xFFFF_FFFF {
        for _ in 1..8, reduce part: untrusted u32 = total ^ byte {
            (part >> 1) ^ ((0 -% (part & 1)) & 0xEDB8_8320)
        }
    }

    rest ^ 0xFFFF_FFFF
}

is_whole(flash: Region, header: ImageHeader) = bool {
    when (validate(header.magic), validate(header.size)) {
        (^magic_word, 64..0x3_0000) -> {
            size: ImageSize = validate(header.size) as ImageSize
            sum = validate(Memory::view(flash, image_place, size, image_sum))
            sum == validate(header.checksum)
        }
        _ -> false
    }
}

leave(change core: Core, program: Region) = never {
    when Boot::entry(program, image_place) {
        Some(entry) -> Boot::jump(core, entry)
        Nothing -> Boot::halt(core)
    }
}

reactor Loader {
    owns core: Core = main_core
    owns program: Region = flash

    on start {
        when ImageHeader::view(Memory::read_bytes(program, header_place, ImageHeader::size)) {
            Ok(header) -> when is_whole(program, header) {
                true -> leave(core, program)
                false -> Boot::halt(core)
            }
            Bad(_) -> Boot::halt(core)
        }
    }
}
```

`Boot::entry` gives `Nothing` when the address is not aligned, or when the first instruction lies outside the region or is no Thumb code. `Boot::jump` takes only an entry that it has tested. `ImageHeader::view` checks the length, and the program checks the rest: the magic number, a size inside the range, and the checksum over every byte of the image. In an emulator it starts a good image, and it halts on a damaged one, a wrong magic number, a size of 0, a size that is too large, and erased flash.

An address outside every region in `build.ves` and every device of the chip stops the build with [V0906](errors.html#V0906).

## Virtual memory

Page table entries are layouts, as below. Mapping a page isn't built yet.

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
