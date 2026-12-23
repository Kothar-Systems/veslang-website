# Branching and patterns
> `when`, coverage, guards, and taking values apart.

## What goes wrong in C

Somebody adds a command and misses one `switch`. The C still builds, and the motor keeps its power.

```case brake
```

## when

`when` is the only branch. Its rows must cover every value and must not overlap, so their order means nothing.

```ves
type Celsius: choice ? -40..125 -> i16 {
    Cold ? -40..-21
    Normal ? -20..85
    Hot ? 86..125
}

severity(reading: Celsius) = u8 {
    when reading {
        Cold -> 2
        Normal -> 0
        Hot -> 3
    }
}
```

`when` gives the value of the row that matched. A row may hold an expression, an assignment or a block.

Leave a case out and the build names it:

```ves stop=V0302:8
type LinkState: choice -> u8 {
    Idle
    Syncing
    Ready
}

rank(state: LinkState) = u8 {
    when state {
        Idle -> 0
        Syncing -> 1
    }
}
```

`_` covers whatever no other row covers. Leaving it out is often better: when a case is added later, the build then stops at every `when` that has no row for it.

## Several values at once

With a tuple, a state machine is written as a table.

```ves
type Event: choice -> u8 {
    Start
    Locked
    Timeout
    Lost
    Reset
}

type LinkState: choice -> u8 {
    Idle
    Syncing
    Ready
}

next(state: LinkState, event: Event) = LinkState {
    when (state, event) {
        (Idle, Start) -> Syncing
        (Syncing, Locked) -> Ready
        (Syncing, Timeout) -> Idle
        (Ready, Lost) -> Syncing
        (_, Reset) -> Idle
        (same, _) -> same
    }
}
```

A small letter name binds what it matches, so `same` is the old state. The last row takes every pair the others leave.

## Patterns

| Pattern | Matches |
|---|---|
| `0`, `true` | That value. |
| `1..9` | A range, both ends included. |
| `Hot`, `Run(speed)` | A case, and the value it carries. |
| `name` | Anything, and binds it. |
| `^last` | The value that `last` already holds. |
| `_` | Anything. |
| `(a, b)` | A tuple. |
| `Window { low, high }` | A record or layout, by field name. |
| `[first, ..rest]` | An array, and what follows. |

```ves
frame_kind(kind: u8, sequence: u8, last: u8, payload: [u8; ..64]) = u8 {
    when (kind, sequence, payload) {
        (0, _, _) -> 0
        (1..9, ^last, _) -> 1
        (1..9, other, [0x7E, ..]) if other != last -> 2
        (1..9, other, []) if other != last -> 3
        (1..9, other, [first, ..]) if other != last and first != 0x7E -> 4
        (10..255, _, _) -> 5
    }
}
```

`if` after a pattern is a guard. It is the only place `if` appears in Ves. A guard counts toward coverage when the build can prove its range.

## A test in one line

```ves
average(total: u32, count: u32) = u32 {
    _ = count > 0 or ret 0

    total / count
}

check average(10, 4) == 2
check average(10, 0) == 0
```

When the test fails, `or ret` leaves the function. Behind that line the build knows that `count` isn't 0, so the division is safe. Without that line, a call whose `count` may be 0 stops the build with [V0410](errors.html#V0410). `_ =` says that nobody needs the result of the test.

## Patterns outside a branch

The same patterns work in an assignment, in `for` and in the parameters of a function written in place.

```ves
type Window: record {
    low: i16
    high: i16
}

limits: Window = Window { low = 20, high = 40 }
message: [u8; 3] = [0x7E, 0x01, 0x02]

Window { low, high } = limits
[header, ..rest] = message
```

`message` has three items, so the build knows that `header` exists. Where it can't, it asks for a `when`.
