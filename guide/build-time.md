# Build time
> Code that runs during the build, checks, and generated declarations.

## Pure calls

A pure function called with known values runs during the build. This table is finished before the image exists.

```ves
crc8_entry(seed: u8) = u8 {
    for _ in 1..8, reduce value: u8 = seed {
        when (value & 0x80) != 0 {
            true -> (value << 1) ^ 0x07
            false -> value << 1
        }
    }
}

crc8_table: [u8; 256] = map(0..255, crc8_entry)
```

`consteval` makes a function run only during the build. It leaves no code in the image, and a call with a value known only at run time stops the build.

```ves
type Percent: u8 ? 0..100

limit_for(percent: Percent) = u16 {
    percent * 40
} $ {
    consteval
}

top_limit: u16 = limit_for(90)
```

`top_limit` is 3600 in the image.

## Checks

A `check` line runs before every build. A false one stops it.

```ves
type Percent: u8 ? 0..100

elapsed(earlier: u32, later: u32) = u32 ? later >= earlier -> later - earlier

scale(level: Percent, full: u16) = u32 -> (full * level) / 100

check elapsed(1000, 2000) == 1000
check scale(50, 4000) == 2000
check for every level: Percent { scale(level, 4000) <= 4000 }
check for every a: u32, b: u32 { (a +% b) -% b == a }
```

`check for every` tries values of the types it names. A `Percent` has 101 values, so the build tries them all. Two `u32` values have too many, so it tries a sample. A sample that passes doesn't settle the line.

## Generators

Generators do the job of macros. A generator writes declarations. It is a pure function that takes names, types and values and returns code.

```ves
type Packet: record {
    kind: u8
    length: u16
}

make_dump(function_name: name, shape: type) = code {
    quote {
        ~function_name(value: ~shape) = none {
            ~(map(fields(shape), (field) -> quote { Log::info("~field = {value.~field}") }))
        }
    }
}

~make_dump(dump_packet, Packet)
```

`quote` holds code and `~` puts a value into it. `fields(shape)` lists the fields of a record or layout. The last line declares a function named `dump_packet` that logs each field of a `Packet`.

[Reading Ves](reading.html#code-that-writes-code) goes through one sign by sign and has the code that it writes.

Every name a generator declares comes from its caller, so a search for `dump_packet` finds the line that made it. Each expansion is written to `build/gen` as a source file you can read and step through.
