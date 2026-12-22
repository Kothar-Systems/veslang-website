# The CPU, C and the GPU
> Single instructions as functions, reserved registers, assembly, C libraries and kernels.

## Instructions

Every instruction of the target is a typed function. The compiler emits that instruction.

```ves
reverse_bits(word: u32) = u32 -> Arm::rbit(word)

narrow(total: i32) = i16 -> Arm::ssat(total, 16)

sleep(change core: Core) = none -> Arm::wfi(core)

check reverse_bits(1) == 0x8000_0000
```

An instruction with no effect is a pure function, so the build can run it, as the `check` line does. One with an effect takes what it touches: `wfi` needs the core.

## Reserved registers

```ves
reserve r10
reserve r9 as frame_base: addr
```

The compiler keeps off `r10` everywhere. `r9` gets a name and a type. The build scans C libraries as well and refuses one that uses a reserved register.

## Assembly

A block of assembly stands only in a function marked `naked`, which has no entry or exit code of its own. It lists the registers it touches.

```ves
stack_top: addr = 0x2001_C000

reset_stub() = never {
    asm touches sp {
        ldr sp, =stack_top
        b Boot::startup
    }
} $ {
    naked
}
```

Names inside the block refer to Ves values and functions.

## C

```ves
extern c "libvendor.a" {
    vendor_crc(data: [u8; ..64], size: usize) = u32 $ {
        stack 312
    }
}

checked_crc(data: [u8; ..64]) = u32 {
    validate(vendor_crc(data, length(data)))
} $ {
    public
}
```

A C function needs a stack figure, since the build can't see inside it. What it returns is untrusted. It never holds a device, and on a chip with an MPU it runs in its own compartment. A bad access inside `vendor_crc` restarts the reactor that called it and leaves the rest running.

## The GPU

`kernel` will build a function for a GPU that Ves drives with no operating system. Each item of the `map` runs as one GPU thread.

```ves stop=V1401:15
type Rgb: record {
    red: u8
    green: u8
    blue: u8
}

grey(pixel: Rgb) = u8 {
    total: u16 = (pixel.red * 77) + (pixel.green * 150) + (pixel.blue * 29)
    total >> 8
}

to_grey(image: [Rgb; 307200]) = [u8; 307200] {
    map(image, grey)
} $ {
    kernel
}
```

The three weights add up to 256, so `total` is at most 65,280 and fits the `u16`. No target names a GPU yet, so today every build stops at the line `kernel`.
