# Types
> Range rules, choices, records, arrays, tuples and generic types.

A new type is `type Name: base`, with an optional `?` rule and an optional `$` block. Types start with a capital letter. Built in types such as `u8` keep small letters.

## Range rules

```ves
type Speed: u16 ? 0..4000
type Percent: u8 ? 0..100
type Even: u16 ? value % 2 == 0
```

The rule holds for every value of the type. A bare range means the value lies in it, and any other rule calls the value `value`. `Speed::low` and `Speed::high` give the ends of the range.

A field of a record can carry a rule in place, as `count: u8 ? 0..4`. A `var` and a parameter can't, so give their type a name first.

A value known during the build is checked during the build:

```ves stop=V0412:3
type Speed: u16 ? 0..4000

too_fast: Speed = 5000
```

## Choices

A choice is one of several cases. `-> u8` names the type of the tag.

```ves
type Command: choice -> u8 {
    Stop
    Run: Speed
}

type MemoryKind: choice -> u32 {
    Usable = 1
    Reserved = 2
    Firmware = 4
}
```

`Run` carries a `Speed`, and `Run(2000)` makes one. A case carries at most one value, and a case that needs several carries a record. A case may fix its tag, as `Usable = 1` does for a number that hardware or firmware defines.

A choice may also cut a number into ranges. The value stays a plain number, and a `when` on it names the cases.

```ves
type Celsius: choice ? -40..125 -> i16 {
    Cold ? -40..-21
    Normal ? -20..85
    Hot ? 86..125
}

peak: Celsius = 90
```

The build checks that the ranges do not overlap and that together they cover the rule. Change `-21` to `-22` and it reports that no case covers -21.

## Records

```ves
type Gains: record {
    proportional: fraction16
    integral: fraction16
} ? integral <= proportional

gains: Gains = Gains { proportional = 0.5, integral = 0.25 }
```

A record is built with its name and every field. Its rule may tie the fields together.

`record of` names the type of the fields once. A field may still name a type of its own.

```ves
type Pixel: record of u8 {
    red
    green
    blue
    depth: u16
}

white: Pixel = Pixel { red = 255, green = 255, blue = 255, depth = 0 }
```

## Arrays and tuples

`[T; n]` holds `n` items. `[T; ..n]` is a view of at most `n` items, which a function can take and `length` can count. A view is lent for one call and never stored.

```ves
stamps: [u32; 8] = [100, 180, 260, 400, 410, 900, 950, 990]

split(word: u16) = (u8, u8) -> (word >> 8, wrap(word, u8))

(high_byte, low_byte) = split(0x1234)
```

`(u8, u8)` is a tuple. A pattern takes it apart.

An array of zeros is `map(0..63, (_) -> 0)`.

## Generic types

A type may take types and numbers in angle brackets, as `Maybe<Packet>` and `Pool<Frame, 8>` do. Each set of parameters is built into its own copy of the code, so nothing is looked up at run time.

Three choices in the library appear everywhere.

| Type | Cases |
|---|---|
| `Maybe<T>` | `Some: T` and `Nothing` |
| `Checked<T>` | `Ok: T` and `Bad: Fault` |
| `Waited<T>` | `Done: T` and `Late` |

Ves has no null. A function that may have no answer gives a `Maybe`, and the caller's `when` must answer `Nothing`.
