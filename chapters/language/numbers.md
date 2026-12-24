# Numbers
> Exact ranges, why a sum can stop the build, and the ways to narrow a result.

## What goes wrong in C

A counter in C runs past the end of its type and comes out negative. Nothing warns you.

```case boeing787
```

## Types

| Type | Holds |
|---|---|
| `u8` `u16` `u32` `u64` | Whole numbers from 0. |
| `i8` `i16` `i32` `i64` | Whole numbers with a sign. |
| `usize` `isize` | As wide as an address of the chip. Sizes, counts and indexes are `usize`. |
| `fraction16` `fraction32` | From -1 up to 1. |
| `fixed32` | 16 bits before the point and 16 after. |
| `f32` `f64` | Floats, with the same bits on every processor. |
| `bool` | `true` or `false`. |

x86-64 and 64 bit RISC-V work out floats on their float unit. The STM32F405, the Pico 2 and 32 bit RISC-V do so for `f32`. The rest is worked out in whole numbers so far, which takes longer and gives the same bits.

## Every result has a range

The build knows the lowest and highest value of every expression. A `u8` plus a `u8` is 0..510. A `u8` minus a `u8` is -255..255. A value must fit where it goes.

```ves
add(first: u8, second: u8) = u16 -> first + second

difference(first: u8, second: u8) = i16 -> first - second

check add(255, 255) == 510
check difference(0, 255) == -255
```

The build tries each `check` line, and a false one [stops it](build-time.html#checks).

Put the sum into a `u8` and the build stops:

```ves stop=V0501:1
add(first: u8, second: u8) = u8 -> first + second
```

A plain `+`, `-` or `*` therefore never overflows. The place where the result lands decides whether the program builds.

## Narrowing with a branch

Splitting on a condition narrows the range in each row. Inside the `true` row below, the build knows that `later` is at least `earlier`, so the difference fits a `u8`.

```ves
rise(earlier: u8, later: u8) = u8 {
    when later >= earlier {
        true -> later - earlier
        false -> 0
    }
}
```

The same works on the result. The guard sets the range for its row.

```ves
add_reading(total: u16, more: u16) = Maybe<u16> {
    when total + more {
        sum if sum <= 65535 -> Some(sum)
        _ -> Nothing
    }
}
```

## Narrowing with a conversion

| Form | What it does |
|---|---|
| `x as T` | Checks that `x` fits. At the `Errors` [proof level](proofs.html) and above, the build stops when it can't prove that. At `Flow` the program checks it as it runs, and faults if it doesn't fit. |
| `wrap(x, T)` | Keeps the low bits that fit. In a type with a range it goes round the range, so with `200..1000` it turns 100 into 901. |
| `clamp(x, T)` | Limits `x` to the range of `T`. Use it for a heater level or a duty. |
| `bits(x, T)` | Reads the same bits as a type of the same width. |

```ves
type Speed: u16 ? 0..4000

wide: u32 = 300
checked: u16 = wide as u16
low_bits: u8 = wrap(wide, u8)
limited: Speed = clamp(wide, Speed)
signed: i32 = bits(wide, i32)
```

A value whose range is proven to fit needs none of them. A `Speed` goes into an `i16` as it is, because 0..4000 fits.

## Wrapping and saturating

Six operators keep a value in its own type.

```ves
tally: u8 = 250
rolled: u8 = tally +% 10
held: u8 = tally +| 10
```

`rolled` is 4 and `held` is 255. `+%` `-%` `*%` wrap around, and `+|` `-|` `*|` stop at the ends. Both use the range rule of the type when it has one, so in a type of `0..9` one more than 9 is 0 with `+%` and 9 with `+|`. The result has the type of the left side, and both sides must have the same sign. When the result goes to a larger type, the build warns with [V0227](errors.html#V0227), since it stopped before the end of that one.

A result that may wrap can't go into a wider type, because the wrap would come too early:

```ves stop=V0507:1
total(count: u8) = u16 -> count +% 200
```

Write `count + 200` to keep every bit, or `(count +% 200) as u16` if you want the wrap at 8 bits.

A type with a range wraps at the ends of its range, so the same rule holds there. With `type Line: usize ? 0..3`, `line *% 16` is always 0. Write `(line as usize) *% 16`.

The difference of two counters that wrap can go either way, as it does for an encoder on a motor. `bits` reads it as a signed number:

```ves
moved(earlier: u16, later: u16) = i16 -> bits(later -% earlier, i16)
```

## Division, shifts and bits

`/` and `%` need a divisor that is not zero. At the `Errors` [proof level](proofs.html) and above, a divisor that may be zero stops the build. Here `input parts` is a [port](reactors.html#ports), and `on input` runs when a message arrives on it:

```ves stop=V0502:6
reactor Splitter {
    var share: u16 = 0
    input parts: u16

    on input parts(count) {
        share = 1000 / count
    }
}
```

`<<` drops the bits it shifts out. `>>` on a signed value keeps the sign.

Bitwise operators need parentheses beside a comparison, a sum or a different bitwise operator.

```ves
flags: u8 = 0x81
top_set: bool = (flags & 0x80) != 0
both: bool = top_set and (flags > 100)
```

`and` and `or` also need parentheses when they meet. [Operators](operators.html) gives the full order.
