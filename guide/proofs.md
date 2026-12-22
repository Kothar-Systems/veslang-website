# Proof levels
> How far a build must prove, what is left for run time, and limits on cycles, stack and energy.

## The four levels

`proof` in `build.ves` sets the level the build must reach. Each level includes the ones before it.

| Level | The build proves |
|---|---|
| `Flow` | Nothing is read before it is written, and untrusted and secret data stay where they belong. |
| `Errors` | No division by zero, no index out of range and no conversion that may fail. |
| `Contracts` | Every `?` rule and every `!` promise. |
| `Timing` | Every limit on cycles, stack, bytes, energy and deadlines. |

A build that can't reach its level stops. Start at `Flow` while the program takes shape, and raise it.

## What happens below a level

A rule the build does not have to prove is checked while the program runs. This program builds at `Flow`:

```ves level=Flow
type Speed: u16 ? 0..4000

reactor Governor {
    var target: Speed = 0
    input requests: u16

    on input requests(request) {
        target = request as Speed
    }
}
```

A request of 5000 breaks the rule of `Speed`. That is a fault: `target` keeps its old value and the reactor restarts. At `Errors` the build refuses the `as`, and the code has to say what a bad request means:

```ves
set_speed(change pwm: PWM, request: u16) = none {
    when request {
        0..4000 -> pwm.compare = request / 4
        _ -> Log::warn("speed {request} refused")
    }
}
```

## Limits

Limits stand in the `$` block of a function or a reaction. The build counts what the code can take, and it stops when that goes over the limit.

```ves
type Percent: u8 ? 0..100

scale(level: Percent, full: u16) = u16 ! 0..full {
    (full * level) / 100
} $ {
    cycles 40
    stack 8
}
```

Ask for 12 cycles and you get this:

```out
error[V0420]: scale can take 18 cycles, and its limit is 12
```

| Limit | Counted over |
|---|---|
| `cycles` | The longest path through the function and what it calls. |
| `stack` | The deepest chain of calls, with the interrupts that may land on top. |
| `bytes` | The machine code of the function. |
| `energy` | A model of the board. |
| `deadline` | The time from the trigger of a reaction to its end. |

The cycle count adds the longest time of each instruction on the longest path. `energy` and `deadline` stop the build for now, with a message that nothing checks them yet.

## The report

Every build writes a report. This is part of one for a motor controller.

```text
stack        Link 184 bytes, Motor 212 bytes, tach 32 bytes, all proven
cycles       Link 2900 bound, flash through the ART cache
             Motor 3100 bound, flash through the ART cache
             scale 40 bound, iram shared with DMA
energy       1.6 uJ per 1 ms worst case, limit 40 uJ
proof        timing reached
releases     deselect called at 1 path end
tested       (a +% b) -% b == a: 10000 samples, seed 0x5EED, not counted as proof
not proven   whether Motor ever receives a command; each reaction is proven to end
secrets      accept declassifies once
```

It separates what was proven from what was only tested, and it lists what the build does not prove.
