# Best features
> What Ves checks and does for you, with the code and what the build says.

Ves isn't released yet, so you can read this and not try it. [Thirteen bugs](../why.html#languages) has what C, C++, Rust and Ada do with the common ones. Their compilers don't work out deadlines, how long flash lasts or whether a board can take over from another.

## Safety rules for every case

A washing machine heats only when there's water in it. The drum turns only behind a locked door, and the door opens only when the water is gone. `is_safe` says so in three lines, and `! is_safe(result, now)` promises it for whatever `drive` gives back.

This version turns the heater on in every wash:

```ves stop=V0411:23 level=Contracts
type Phase: choice -> u8 {
    Idle
    Washing
    Draining
}

type Inputs: record of bool {
    is_full
    is_empty
}

type Outputs: record of bool {
    lock
    heater
    motor
}

is_safe(parts: Outputs, now: Inputs) = bool {
    ((not parts.heater or now.is_full) and (not parts.motor or parts.lock) and
        (parts.lock or now.is_empty))
}

drive(phase: Phase, now: Inputs) = Outputs ! is_safe(result, now) {
    when phase {
        Idle -> ret Outputs { lock = not now.is_empty, heater = false, motor = false }
        Washing -> ret Outputs { lock = true, heater = true, motor = true }
        Draining -> ret Outputs { lock = true, heater = false, motor = false }
    }
}
```

If the water runs out halfway, that heater burns dry. With `heater = now.is_full` it builds. The build proves the rule for every phase and every sensor, so nobody has to think of the case first. [Contracts](contracts.html) has more on promises.

## A simulated motor move

A stepper motor speeds up, runs and slows down again. If the sum is wrong it stops one step late. `too_far` plays a whole move, and the `check` lines do that each time you build:

```ves stop=V1703:29
type Speed: i32 ? 0..1600

next(speed: Speed, left: i32) = Speed {
    when left > speed and speed < 1600 {
        true -> speed + 1
        false -> when speed > 0 {
            true -> speed - 1
            false -> speed
        }
    }
}

too_far(steps: i32) = i32 ? steps > 0 and steps < 5000 {
    var speed: Speed = 0

    for gone in 0..6000 {
        left: i32 = steps - gone

        when speed == 0 and left <= 0 {
            true -> ret 0 - left
            false -> speed = next(speed, left)
        }
    }

    1000
}

check too_far(3200) == 0
check too_far(3199) == 0
```

An even move is right, and an odd one goes a step too far. The mistake is `left > speed`, and `left > speed + 1` cures it. On a machine you'd find this weeks later. None of the `check` lines take up room on the chip.

## Shared work between boards

Three boards share a motor, a camera and a map. The plan says who does what and who takes over. The `check` line tries every way to lose one board, and the build stops when a board would get more than it can do.

Here the camera takes 70 percent of a board. Lose board 1, and board 2 has the map and the camera, which is 110:

```ves stop=V1703:9
use Alph::Cluster::Plan

plan: [Plan::Duty<3>; 3] = [
    Plan::Duty { boards = [0, 1, 2], kind = Exclusive, load = 30 },
    Plan::Duty { boards = [1, 2, 0], kind = Shared, load = 70 },
    Plan::Duty { boards = [2, 0, 1], kind = Shared, load = 40 },
]

check Plan::find_worst_load(plan, 3, 1) <= 100
```

At 50 percent it builds. You can cut the power to a board on the [Ecosystem](../ecosystem.html#alph) page, and [Boards that work together](alph.html) has the rest.

## Commands that run once

A rover tells its arm to drop a sample. The answer gets lost, so the rover asks again. `Once` keeps a ledger, and the arm looks up what became of the first request.

This program forgets one answer. A reset came while the sample was dropping, and nobody knows if it fell:

```ves stop=V0302:4
use Alph::Once

drop_sample(change ledger: Once::Ledger<u16, 4>, ticket: Once::Ticket) = none {
    when Once::ask(ledger, ticket, (_) -> true) {
        Run -> {
            Log::info("the sample drops")
            _ = Once::finish(ledger, ticket, 1)
        }
        Answered(_) -> Log::info("it has dropped already")
        Running -> Log::info("it is dropping")
        Forgotten -> Log::info("that ticket is too old")
        Busy -> Log::info("ask again later")
        Elsewhere(_) -> Log::info("that ticket is for another ledger")
    }
}
```

Every `when` in Ves works this way. [Branching](branching.html) has more.

## Time limits

A reaction can have a deadline. The build adds up the longest way through the code and everything that can run before it ends.

```ves stop=V0427:7
reactor Blinky {
    owns led: Pin = Board::led

    on every 10ms {
        GPIO::toggle(led)
    } $ {
        deadline 1us
    }
}
```

`cycles`, `stack` and `bytes` are limits too, on any function. Deadlines work on the STM32F405 so far. [Proof levels](proofs.html#limits) lists them all.

## Ownership of DMA buffers

`DMA::start` moves the buffer into a token. Until the transfer ends, nobody can read it.

```ves stop=V1001:7
type Frame: dma [u8; 64] $ {
    region sram
}

fill(change channel: DMAChannel, usart: USART in On, take frame: Frame) = Frame {
    token = DMA::start(channel, frame, ref usart.data, 5)
    head: u8 = frame[0]

    when wait token within 10_000 cycles {
        Done(bytes) -> bytes
        Late -> DMA::abort(token)
    }
}
```

The wait has a limit in cycles, and the row `Late` says what happens then. [DMA](dma.html) has rings and half transfers.

## A count shared with an interrupt

An interrupt adds to `pulses` between the read and the write, and that pulse is gone. The build finds the gap:

```ves stop=V1513:8
pulses: atomic u32 = 0

reactor Counter {
    var total: u32 = 0

    on every 100ms {
        total = total +% pulses
        pulses = 0
    }
}

interrupt timer2 {
    Atomic::add(pulses, 1)
}
```

`total = total +% Atomic::swap(pulses, 0)` does both in one step. [Reactors](reactors.html) explains who may share what.

## Ranges of numbers

The build works out the range of every sum. In C this one wraps when both numbers are large. In Ves it gives the middle:

```ves
middle(low: u32, high: u32) = u32 -> (low + high) / 2

check middle(4_000_000_000, 4_000_000_000) == 4_000_000_000
```

A result that may not fit stops the build, and the message gives the numbers:

```ves stop=V0501:3
type Percent: u8 ? 0..100

scale(level: Percent, full: u16) = u16 -> full * level
```

## Checked indexes

`best` starts at 0 and only ever takes a value of `at`. So the build knows it lies in the list, and the program needs no test when it runs.

```ves
loudest(levels: [u16; 8]) = usize {
    var best: usize = 0

    for at in 1..7 {
        when levels[at] > levels[best] {
            true -> best = at
            false -> none
        }
    }

    best
}

check loudest([3, 9, 4, 1, 12, 5, 0, 2]) == 4
```

Go one too far and it stops:

```ves stop=V0504:5
loudest_of(levels: [u16; 8]) = usize {
    var best: usize = 0

    for at in 1..8 {
        when levels[at] > levels[best] {
            true -> best = at
            false -> none
        }
    }

    best
}
```

## Directions with a frame

A sensor sits at an angle in a drone, and the drone tilts over the ground. Mix up the order of the two turns and the build stops:

```ves stop=V0611:9
frame sensor
frame body
frame world

sensor_to_world(
    mount: Transform<sensor, body>,
    attitude: Transform<body, world>,
) = Transform<sensor, world> {
    Transform::join(attitude, mount)
}
```

Units work the same way, and neither takes a byte in the image. [Units, frames and age](units.html) has both.

## Secrets

The time a branch takes gives away what it looked at. So a `secret` can't decide one:

```ves stop=V1102:2
check_key(key: secret u8) = u8 {
    when key {
        0 -> 0
        _ -> 1
    }
}
```

The build then walks the finished machine code and checks it again. It also clears a secret from the registers and the stack when the function that used it is done. [Crypto](crypto.html) builds on this.

## Settings in flash

A journal is a record in flash. A new one never touches the one before, so a write that is cut short loses only itself. The flash wears out all the same, and the build knows how fast:

```ves stop=V0429:5
type Totals: journal in flash version 1 {
    seconds: u32 = 0
} $ {
    period 1s
    lifetime 10
}

reactor Meter {
    owns storage: Region = flash
    var totals: Totals

    on start {
        totals = Totals::recover(storage)
    }

    on every 1s {
        totals.seconds = totals.seconds +| 1
        _ = Totals::commit(totals, storage)
    }
}
```

Commit every 5 seconds and it builds. [Journals](journals.html) has reading, writing and moving old settings to new firmware.

## Faults in one reactor

When a rule breaks, the reactor it broke in starts again and the others keep running. You say what each pin does in between:

```ves
power_latch: Pin = pb5 $ {
    output
    fault high
}
```

[When a reaction faults](reactors.html#when-a-reaction-faults) has the whole order.

## Checks in the build

A `check` line runs each time you build. `for every` tries all values of a small type.

```ves
use Checksum

type Percent: u8 ? 0..100

duty(level: Percent, full: u16) = u32 -> (full * level) / 100

check Checksum::crc32("123456789") == 0xCBF4_3926
check for every level: Percent { duty(level, 4000) <= 4000 }
```

None of it goes into the image. [Build time](build-time.html) has tables and generators.
