# Repetition
> Library functions, `for`, recursion that must end, and waiting on hardware.

Ves has no `while`. Every loop has a bound the build can see, and [that lets it count cycles](proofs.html#how-the-build-counts-cycles).

## What goes wrong in C

This C waits for a sensor that never answers. It waits forever.

```case thruster
```

## Library functions

A body of one short expression uses a library function.

```ves
elapsed(earlier: u32, later: u32) = u32 -> later -% earlier

stamps: [u32; 8] = [100, 180, 260, 400, 410, 900, 950, 990]
gaps: [u32; 7] = map(1..7, (index) -> elapsed(stamps[index - 1], stamps[index]))
total: u64 = sum(gaps)
```

`1..7` is the list of numbers from 1 to 7, both ends included. They are `usize`. `[]` is a list with nothing in it. The library has `map`, `each`, `reduce`, `keep`, `find`, `any`, `all`, `count`, `sum`, `min`, `max`, `zip` and `enumerate`. All of them compile to a plain loop. `zip` and `enumerate` stand only where a list goes: after `in`, or inside the call of another one.

## for

This prints three lines, and `1..3` includes both ends:

```ves
reactor Counter {
    on start {
        for turn in 1..3 {
            Log::info("turn {turn}")
        }
    }
}
```

A `for` can carry a total through its rounds and give it back at the end:

```ves
type MemoryKind: choice -> u32 {
    Usable = 1
    Reserved = 2
}

type MemoryEntry: record {
    length: u64
    kind: MemoryKind
}

usable_bytes(entries: [MemoryEntry; ..128]) = u64 {
    for entry in entries, reduce total: u64 = 0 {
        when entry.kind {
            Usable -> total +| entry.length
            _ -> total
        }
    }
} $ {
    stack 64
}
```

| Form | Gives |
|---|---|
| `for item in list { }` | Nothing. The body runs for its effect. |
| `for item in list, reduce total: T = 0 { }` | The last total. The value of the body is the next total. |
| `for item in list, collect { }` | An array of the values of the body. |

`stack 64` is a [limit](proofs.html#limits). `vectorized` asks for [SIMD](cpu.html#simd) instructions. x86-64, Arm 64 under Linux, the STM32F405 and the Pico 2 have them. On RISC-V and on the first Pico it stops the build with [V0421](errors.html#V0421).

## Recursion

A function that calls itself takes more stack each time. Here the sender decides how many times.

```case brackets
```

Recursion suits work where each step consumes a different amount, such as fields that carry their own length. The call must be the last thing the function does, and `decreases` names the parameter that falls on every call.

```ves
fields_end(bytes: [u8; ..64], fields: usize, start: usize) = usize {
    when fields {
        0 -> start
        left -> when start < length(bytes) {
            true -> fields_end(bytes, left - 1, start + 1 + bytes[start])
            false -> start
        }
    }
} $ {
    decreases fields
}
```

It runs in constant stack. Without `decreases` the build stops with [V0801](errors.html#V0801).

## Waiting on hardware

`wait` polls a condition of the hardware for at most a given number of cycles.

```ves
read_byte(change usart: USART in On) = Waited<untrusted u8> {
    when wait usart.status.received within 1000 cycles {
        Done(_) -> Done(usart.data)
        Late -> Late
    }
}
```

A device that never answers costs 1000 cycles here, and the caller has to say what happens then.
