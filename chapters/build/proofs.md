# Proof levels
> How far a build must prove, what is left for run time, and limits on cycles, stack and energy.

## The four levels

`proof` in `build.ves` sets the level the build must reach. Each level includes the ones before it.

`ves new` writes `Errors`, and the listings of this guide build at that level unless a line under one says otherwise.

| Level | The build proves |
|---|---|
| `Flow` | Nothing is read before it is written, and untrusted and secret data stay where they belong. |
| `Errors` | No division by zero, no index out of range, no conversion that may fail, and every `?` rule at a call. |
| `Contracts` | Every `!` promise and every rule on the state of a reactor. |
| `Timing` | Every limit on cycles, stack, bytes, energy and deadlines. |

A build that can't reach its level stops. Start at `Flow` while the program takes shape, and raise it.

At `Timing`, a program for the STM32F405 with a `deadline` needs the line `costs = STM32F405` in `build.ves`. With it you take our table of cycles as it is. No manual gives the longest time of a device access on this chip, and nobody has measured it.

A rule that holds an `or` needs the same test in front of the call, word for word. Say it another way, and the build refuses a call that is right. A `when` with a row for each side builds too.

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
| `energy` | A model of the board. No board has one yet. |
| `deadline` | The time from the trigger of a reaction to its end. |

The cycle count adds the longest time of each instruction on the longest path. `deadline` uses the same table of cycles, and [Priority and deadlines](reactors.html#priority-and-deadlines) has an example. The time that a failed check takes isn't counted. Cycles are counted for the Cortex-M4 only, so a limit on them stops the build for other chips. The prover has had faults of its own, and [What works](../works.html) has the wrong programs that still build.

## How the build counts cycles

No tool can tell for every program whether it ends. This is the halting problem, and Ves doesn't solve it. It takes only code that has a limit on each repetition:

| Code | Its limit |
|---|---|
| `for` | The items or the range it goes through. |
| A function that calls itself | `decreases` names a number that falls on each call. |
| `wait` | `within` gives the most cycles it may wait. |
| A reactor | It runs for as long as the chip does, and each reaction has to end. |

There is no `while`. The build refuses a repetition without a limit, even in a program that would end.

So the longest path is a sum. This loop takes 11 cycles for each sample and 6 around it, which makes 8 × 11 + 6 = 94:

```ves
add_all(samples: [u32; 8]) = u32 {
    var total: u32 = 0

    for sample in samples {
        total = total +% sample
    }

    total
} $ {
    cycles 94
}
```

With 16 samples the build counts 182.

## The report

`ves report` prints what the build knows about a program. This is the start of the one for [the serial receiver](program-console.html):

```text
Memory
     3560 of 1048576 bytes of flash for code, constants and first values
      256 of 114688 bytes of sram for values

Stack at its worst
      228 bytes for the schedule and all it runs
       68 bytes for interrupt line 12, which runs Receiver on dma half receive
        0 bytes for the interrupt nothing holds back, which runs Bare::take_exception on a stack of its own
        0 bytes for a hard fault, which runs Bare::take_exception on a stack of its own
        8 bytes for the tick of the clock, which runs Bare::count_tick
      448 bytes in all, with 36 for the registers each interrupt saves
   114112 bytes are left for it
```

Then come all functions, the largest first. These are some of them:

| Function | Bytes | Stack | Cycles |
|---|---|---|---|
| the schedule | 1170 | 228 | unknown |
| `Receiver on dma half receive` | 216 | 68 | 4254, untested |
| `Bare::count_tick` | 208 | 8 | 427, untested |
| `DMA::facts_of` | 56 | 12 | 2029, proven |
| `Registers::write_all` | 48 | 16 | 668, untested |

The build often puts a function into the code that calls it. The report measures such a function alone, and names the code that holds it.

`untested` means that the function reaches a device, and no manual gives the time of that. `unknown` means that the build can't tell. The report also lists each `validate` and `declassify`, each release the build added, and each `clamp` that can lose a value, with the values it loses.
