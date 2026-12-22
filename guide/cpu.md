# The CPU, C and the GPU
> Single instructions as functions, reserved registers, assembly, C libraries and kernels.

## Instructions

Many of the target's instructions are typed functions. The compiler emits that instruction.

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

The compiler keeps off `r10` everywhere. `r9` gets a name and a type.

## Assembly

A block of assembly stands only in a function marked `naked`, which has no entry or exit code of its own. It lists the registers it touches.

```ves
stack_top: addr = 0x2001_BF00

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

```ves unprotected=vendor_crc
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

C calls don't work yet. The build can't link a C library, so it stops at the first call with [V0807](errors.html#V0807).

The declaration is checked already. A C function needs a stack figure, since the build can't see inside it, and what it returns is untrusted. It can also write to any memory, so `build.ves` has to name it, as `unprotected = [vendor_crc]`. Without that line the build stops with [V0805](errors.html#V0805).

## The GPU

`kernel` will build a function for a GPU that Ves drives with no operating system. Each item of the `map` runs as one GPU thread.

```ves stop=V1401:15
type RGB: record {
    red: u8
    green: u8
    blue: u8
}

grey(pixel: RGB) = u8 {
    total: u16 = (pixel.red * 77) + (pixel.green * 150) + (pixel.blue * 29)
    total >> 8
}

to_grey(image: [RGB; 307200]) = [u8; 307200] {
    map(image, grey)
} $ {
    kernel
}
```

The three weights add up to 256, so `total` is at most 65,280 and fits the `u16`. No target names a GPU yet, so today every build stops at the line `kernel`.
