# Contracts
> What a caller must make true, what a function promises, and the claims that become limits.

## What the caller must make true

`?` on a function is a rule on its parameters. It holds at every call.

```ves
ordered(earlier: u32, later: u32) = bool -> later >= earlier

elapsed(earlier: u32, later: u32) = u32 ? ordered(earlier, later) -> later - earlier
```

A rule may be an expression or a pure function that gives a `bool`. At the level `Errors`, which `ves new` writes, the build proves it at each call. [Proof levels](proofs.html) has the others. A call with known values that breaks it stops at once:

```ves stop=V0413:3
midpoint(low: u32, high: u32) = u32 ? low <= high ! low..high -> low + ((high - low) / 2)

middle: u32 = midpoint(40, 20)
```

A call the build can't prove stops too. A function without `public` passes the rule on to its own callers, so the build stops where the value comes from. Splitting on the value supplies the proof:

```ves mark=9
midpoint(low: u32, high: u32) = u32 ? low <= high ! low..high -> low + ((high - low) / 2)

reactor Halfway {
    var middle: u32 = 0
    input lows: u32

    on input lows(low) {
        when low {
            0..1000 -> middle = midpoint(low, 1000)
            _ -> middle = 1000
        }
    }
}
```

## What the function promises

`!` after the result type is a promise about the result. Callers may rely on it. From the level `Contracts` on the build proves it from the body, and below that the program checks it as it runs.

```ves
type Percent: u8 ? 0..100

headroom(level: Percent) = Percent ! result + level == 100 -> 100 - level
```

A bare range after `!` means the result lies in it, as `! low..high` does above. A range with fixed ends goes in the result type.

## Claims

A `$` block after a declaration holds every claim about how it is built, placed and checked, one on each line.

```ves
type Percent: u8 ? 0..100

scale(level: Percent, full: u16) = u16 ! 0..full {
    (full * level) / 100
} $ {
    cycles 40
    stack 8
}
```

`cycles 40` and `stack 8` are [limits](proofs.html#limits), and the build stops when the function goes over one. An entry with no effect is an error.

[Claims](claims.html) lists every entry and where it may stand.

## Rules on state

A reactor may hold a rule over its own state. It must hold after every reaction. The build checks it at the `Contracts` [level](proofs.html) and above.

```ves stop=V1505:12 level=Contracts
type Speed: u16 ? 0..4000

reactor Governor {
    var target: Speed = 0
    ghost var received: u32 = 0
    input requests: u16
    ? target <= 3000

    on input requests(request) {
        received = received +% 1
        target = clamp(request, Speed)
    }
}
```

`clamp` limits `target` to 4000, and the rule asks for 3000. A `ghost var` exists only for proofs and takes no bytes in the image.
