# Functions
> The shape of a function, the four ways to pass a parameter, and which functions are pure.

## Shape

A function is its name, its parameters, `=` and its result type. There is no keyword in front.

```ves
type Speed: u16 ? 0..4000

double(value: Speed) = u16 -> value * 2

record_hit(change counter: u32) = none {
    counter = counter +| 1
}
```

A body of one expression goes after `->`. A longer body goes in braces, and its last expression is its value. `ret` leaves early. `none` means the function gives nothing, and `never` means it does not return.

`ves fmt` picks between the two forms, so one function has one layout. A signature too long for 100 columns puts one parameter on each line.

## Passing a parameter

The signature says what the function may do with each argument.

| Form | Meaning |
|---|---|
| `level: u16` | Reads the caller's value. No copy is made, whatever its size. |
| `copy entry: Entry` | Gets its own copy, which it may change. |
| `change counter: u32` | Updates the caller's value in place. |
| `take frame: Frame` | Moves the value in. The caller's name ends. |

```ves
type MemoryEntry: record {
    base: u64
    length: u64
}

trimmed(copy entry: MemoryEntry) = MemoryEntry {
    entry.length = entry.length -| 4096

    entry
}
```

`trimmed` shortens its own copy, and the caller's entry stays as it was.

One value can't be passed as `change` and used again in the same call, so a value never changes while a function uses it:

```ves stop=V0523:9
add_to(change total: u32, step: u32) = none {
    total = total +% step
}

reactor Doubler {
    var total: u32 = 1

    on every 10ms {
        add_to(total, total)
    }
}
```

## Calls

Every call has parentheses. There are no default arguments, no named arguments and no overloading. A function that belongs to a type is reached through the type, as `Clock::hertz(clock)`. A dot reaches a field and nothing else, so Ves has no methods. A call doesn't show which arguments the function changes. The function says so with `change` in its first line.

## Function arguments

A function may take another function. The argument is a named function, or one written in place as `(a, b) -> expression`.

```ves
type Reading: record {
    channel: u8
    value: u16
}

channel_total(readings: [Reading; ..32]) = u32 {
    chosen: Bounded<Reading, 32> = keep(readings, (reading) -> reading.channel == 2)
    values: Bounded<u16, 32> = map(chosen, (reading) -> reading.value)

    sum(values)
}
```

`Bounded<Reading, 32>` is a list of at most 32 readings that knows how many it holds.

A function argument is always inlined. It can't be stored, returned or called through a variable, so the build knows the target of every call. Stack and cycle limits are worked out from those calls.

## Pure functions

A function with no hardware in its parameters and no `change` or `take` can have no effect. The build marks it pure and may run it during the build. Pass a device, a pin or a region of memory as a parameter, so the signature names what the function uses.

```ves
baud_divisor(clock: Clock, baud: u32) = u16 ? baud > 0 -> clamp(Clock::hertz(clock) / baud, u16)
```

The `?` behind the result speaks of the parameters. A caller has to make `baud > 0` true, or its call stops the build.

`Log` is the exception. It writes only to the debug trace, so the build counts a function that logs as pure.
