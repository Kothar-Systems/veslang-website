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

The compiler never uses `r10`. `r9` gets a name and a type.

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

Ves links C functions out of an archive, the `.a` file a vendor gives you. This one works out a checksum:

```c file=vendor.c title=crc.c
```

Pack it and put `libvendor.a` beside `build.ves`:

```sh
gcc -O2 -c crc.c
ar rcs libvendor.a crc.o
```

The program declares the function and calls it with the characters 1 to 9:

```ves file=vendor.ves title=src/main.ves unprotected=vendor_crc
```

C can write to any memory, so `build.ves` has to name each C function the program calls, as `unprotected = [vendor_crc]`. Without that line the build stops with [V0805](errors.html#V0805). With it the program prints:

```out
crc 3421780262
```

Python's `zlib` gives the same number.

A C function needs a stack figure, since the build can't see inside it. What it returns is untrusted until `validate` takes it in.

Names in Ves start with a small letter. When the name in C doesn't, `name` gives it:

```ves
extern c "libhal.a" {
    hal_delay(count: u32) = none $ {
        name "HAL_Delay"
        stack 64
    }
}
```

C archives link on x86-64 and on Cortex-M. A whole number, a `bool` and an address cross as they are. A list or a record crosses as its address. Floats don't cross yet, and neither do 64 bit numbers on a Cortex-M. The build stops there with [V0807](errors.html#V0807), and also at C++ that has to run before the program starts.

We linked newlib, with its math library, and libgcc. Nobody has tried an archive from a chip vendor yet.

## The GPU

`kernel` will build a function for a GPU that Ves drives with no operating system. Each item of the `map` runs as one GPU thread.

```ves stop=V1401:16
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
