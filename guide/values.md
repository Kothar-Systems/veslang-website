# Values
> Naming a value, state that changes, text, and how a literal gets its type.

## Fixed values

A value is a name, a type and an expression. It never changes.

```ves
limit: u16 = 1000
greeting: text = "ready"
banner: text = "limit {limit}"
```

A value outside a function writes its type and is worked out during the build. Only a [pattern](branching.html) that takes a result apart leaves the types to the build. `limit` takes no storage, since the build puts 1000 into each instruction that uses it. This is the job `#define` does in C, with a type and a scope.

`banner` is `limit 1000` in the image. Braces in text take a value known during the build. `\n` ends a line, `\t` is a tab, and `\"`, `\\`, `\{` and `\}` stand for the sign itself. A text also goes where a list of bytes is asked for.

## Whole numbers

`u8` is a whole number from 0 to 255, and the 8 says how many bits it takes. `u16` ends at 65,535 and `u32` at 4,294,967,295. `i8`, `i16` and `i32` have a sign, so `i8` goes from -128 to 127. [Numbers](numbers.html) has the rest.

## State

`var` marks a value that changes.

```ves
reactor Ticker {
    var hits: u32 = 0

    on every 10ms {
        hits = hits +% 1
    }
}
```

`+%` adds and wraps to 0 at the end of the type. [Numbers](numbers.html) explains why a plain `+` would stop the build here.

Assigning to a name without `var` stops the build. So does assigning to a parameter that is only read:

```ves stop=V0213:2
halve(level: u16) = u16 {
    level = level / 2

    level
}
```

## Names inside a body

Inside a body a name may leave its type off when the value already has one.

```ves
type Window: record {
    low: i16
    high: i16
}

span(window: Window) = u16 {
    gap = window.high -| window.low

    clamp(gap, u16)
}
```

`-|` subtracts and stops at the ends of the type, and `clamp` limits a number to a type. [Numbers](numbers.html) covers both.

A bare literal has no type of its own. It takes one from where it goes: a typed name, a parameter, a field or the other side of an operator. Where nothing gives it a type the build stops with [V0506](errors.html#V0506).

## Literals

| Form | Example |
|---|---|
| Decimal, with `_` between digits | `115_200` |
| Hexadecimal | `0x4002_0000` |
| Fraction or float | `0.25` |
| Time | `500ms`, `40us`, `1s` |
| Size | `2KiB`, `1MiB` |
| Energy | `40uJ` |
| Cycles | `200 cycles`, after `within` in a `wait` |
| Text | `"speed {speed}"` |
| Array | `[0x7E, 0x01, 0x02]` |
| Tuple | `(high, low)` |

A time is a whole count of nanoseconds. `60s` is 60,000,000,000 and no `u32` holds that, so `ticks > 60s` stops the build when `ticks` is a `u32`. Keep a time in a `u64`.

## Values with no first value

A value may leave off `=` when its `$` block says where its bytes come from. `zeroed` puts it in zero filled RAM at no cost in flash. `region noinit` keeps what was there before the reset, and it needs a region named `noinit` in [build.ves](projects.html#the-project-file). `linear` means that the value [can't be copied](memory.html#values-that-must-be-given-back).

```ves
var samples: [i16; 64] $ {
    zeroed
    linear
}
```

A reactor's `var` may also leave off `=` when `on start` sets it. The build checks that nothing reads it first.
