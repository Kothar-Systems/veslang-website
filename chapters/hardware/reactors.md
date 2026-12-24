# Reactors
> State, reactions, ports, priorities, restarts and raw interrupts.

Reactors and raw interrupts are the only concurrency in Ves. There are no threads and no locks.

## What goes wrong in C

The interrupt lands between reading the count and clearing it, and the C loses that count.

```case hits
```

Reading an `atomic` value and then clearing it in a second step loses counts the same way, so that stops the build too, with [V1513](errors.html#V1513). `Atomic::swap` does both in one. The build still misses a few forms of this mistake, and [What works](../works.html#gap) lists them.

## The parts of a reactor

```ves
type Speed: u16 ? 0..4000

type Command: choice -> u8 {
    Stop
    Run: Speed
}

pulses: atomic u32 = 0

motor_pwm: PWM = pwm1 $ {
    pins pa8
}

reactor Motor {
    owns pwm: PWM = motor_pwm
    var target: Speed = 0
    var measured: u16 = 0
    input commands: Command
    ? measured <= Speed::high

    on start {
        pwm.compare = 0
    }

    on input commands(command) {
        when command {
            Stop -> target = 0
            Run(speed) -> target = speed
        }
    } $ {
        priority 2
    }

    on every 1ms {
        measured = clamp(Atomic::swap(pulses, 0), Speed)
        pwm.compare = target / 4
    } $ {
        priority 4
        stack 256
    }
}
```

| Line | What it does |
|---|---|
| `owns` | Takes a device, pin, region or DMA channel. One reactor owns each. |
| `var` | State that lasts between reactions, and through a restart. |
| `input`, `output` | Ports for messages. |
| `?` | A rule that must hold after every reaction. |
| `on` | A reaction. |

Two reactors that take one device stop the build:

```ves stop=V1503:14
port: USART = usart1 $ {
    pins pa9, pa10
}

reactor Reader {
    owns uart: USART = port

    on every 10ms {
        Log::info("reading")
    }
}

reactor Writer {
    owns uart: USART = port

    on every 10ms {
        Log::info("writing")
    }
}
```

## Reactions

| Trigger | Runs |
|---|---|
| `on start` | At boot, and after each restart. |
| `on every 1ms` | On a timer. The first time is one period after the start. |
| `on interrupt usart1` | On an interrupt line. |
| `on input commands(command)` | When a message arrives. |
| `on dma half ring(lower)` | When DMA has filled the first half of a buffer. |
| `on dma full ring(upper)` | When DMA has filled the second half. |

The reactions of one reactor never overlap, so state needs no protection.

A reactor has no way to sleep in the middle of a reaction. For a light that is on for 100 ms and off for 900, count the steps:

```ves
type Step: u8 ? 0..9

reactor Beacon {
    owns led: Pin = Board::led
    var step: Step = 0

    on every 100ms {
        when step {
            0 -> GPIO::high(led)
            _ -> GPIO::low(led)
        }

        step = step +% 1
    }
}
```

`+%` goes round the range of `Step`, so 0 comes after 9.

## Ports

Reactors send each other values.

```ves
reactor Source {
    output levels: u8

    on every 10ms {
        send(levels, 5)
    }
}

reactor Sink {
    var latest: u8 = 0
    input levels: u8

    on input levels(level) {
        latest = level
    }
}

connect Source.levels -> Sink.levels
```

`connect` joins an output to an input of the same type. A port has room for everything the program can send in one moment. The build works that out, and above 4,096 values it stops with [V1508](errors.html#V1508). A reactor can't read the state of another one. Its name is no value outside, so that stops the build too. A `var` outside every reactor belongs to the one that `owns` it, or you get [V1501](errors.html#V1501).

An interrupt or a DMA channel can send while the reader is still held up, and the build can't tell for how long. It stops with [V1508](errors.html#V1508) until the reader says what happens to a value that finds the port full. `overrun latest` keeps the newest, `overrun drop` keeps the oldest, and `overrun fault` restarts the reader:

```ves
reactor Motor {
    owns pace: Timer = timer2
    output reports: u32
    var count: u32 = 0

    on start {
        pace = Timer::start(pace, apb1_clock, 1_000_000, 1000)
        pace.interrupts.elapsed = true
    }

    on interrupt timer2 {
        _ = Timer::take_elapsed(pace)
        count = count +% 1
        send(reports, count)
    } $ {
        priority 1
    }
}

reactor Display {
    input reports: u32
    var newest: u32 = 0

    on input reports(report) {
        newest = report
    } $ {
        overrun latest
    }
}

connect Motor.reports -> Display.reports
```

## Priority and deadlines

Priority 0 is the most urgent. An interrupt, a timer or an input with a smaller number interrupts a reaction of another reactor with a larger one. A timer or an input without a number is less urgent than all that have one. Reactions of one reactor wait for each other. Timers and inputs may use four such levels in a program.

A timer that interrupts others costs a little more. On the Pico 2 each beat takes about 120 cycles, and one without a number takes about 80. Both Picos have alarms for three levels with timers. A fourth level, and each one on the Feather, starts up to 9 µs early and waits for the exact time, and what is less urgent waits with it. Under Linux the numbers only put timers and inputs in order.

`deadline` limits the time from the trigger of a reaction to its end. The build adds the longest way through the reaction to everything that can run before it ends. If that takes too long, the build stops:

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

With `deadline 500us` it builds, and `ves report` lists where the time goes:

```text
Deadlines, from the trigger to the end
    Blinky on every 10ms: 620 cycles of the 8000 that 500us leaves, untested
    the time of a device access is printed nowhere and was not measured
    307  what is left of the start of the program
    74  Blinky on every 10ms
    166  a round of the schedule that moves the time on
    73  the interrupt of the clock
```

74 is the whole of `on every 10ms`, with what the build adds around your lines. Deadlines work on the STM32F405 only. The build has no table of cycles for other processors yet, and we haven't measured one on a chip. A program that writes its flash can't have one yet. The time a failed check takes isn't counted.

`gap 1ms` states the least time between two interrupts. `overrun drop`, `overrun latest` and `overrun fault` say what happens to a trigger that arrives while its reaction still runs.

## When a reaction faults

A reaction works on a copy of its state and commits at the end. If a rule breaks inside it, the copy is thrown away, no message is sent, and the reactor restarts: its DMA stops, `on start` runs again and its journal is read back. The other reactors keep running.

The state then holds what it held before the reaction that failed. Set in `on start` what has to begin again.

A write to a pin or a device happens at once, so a later fault in the same reaction doesn't take it back. Before the reactor starts again, each of its output pins goes back to the level it had at boot. `output high` sets that level, and `fault high` or `fault low` names another one for after a fault:

```ves
power_latch: Pin = pb5 $ {
    output
    fault high
}
```

`build.ves` sets the limit. With `faults = Restart { limit = 3, within = 1s, then = ResetBoard }`, a fourth fault within one second resets the board.

A crash record keeps what went wrong through the reset, so a reactor can send it on the next boot. It needs a region named `noinit` in `build.ves`. Two regions can't overlap, so its 1 KiB comes from the end of `sram`:

```ves title=build.ves
flash: Region = Region { start = 0x0800_0000, size = 1MiB }
sram: Region = Region { start = 0x2000_0000, size = 111KiB }
noinit: Region = Region { start = 0x2001_BC00, size = 1KiB }

build: Project = Project {
    entry = "src/main.ves",
    board = FeatherF405,
    regions = [flash, sram, noinit],
    proof = Errors,
    faults = Restart { limit = 3, within = 1s, then = ResetBoard },
}
```

This reactor sends the record:

```ves
reactor Reporter {
    owns uart: USART = Board::console
    owns records: Region = noinit

    on start {
        uart = UART::start(uart, apb1_clock, 115_200)
        Crashlog::send(records, uart)
    }
}
```

## Raw interrupts

A raw interrupt runs outside the schedule, for timing too tight for a reactor. It owns nothing and has no ports, and it may touch only atomic values and `Log`.

```ves
pulses: atomic u32 = 0

tach_pin: Pin = pa0 $ {
    input
    interrupt tach rising
}

interrupt tach {
    Atomic::add(pulses, 1)
} $ {
    priority 0
}
```

The build turns the line on at boot, and it clears the edge each time the interrupt runs. `atomic` is the one kind of value that two pieces of code may share. A raw interrupt that touches a plain `var` stops the build with [V1502](errors.html#V1502). To work with a device, let a reaction read what the interrupt counted.
