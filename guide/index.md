# Introduction
> What Ves is for, how a program is put together, and how to read this guide.

Ves is a language for firmware, drivers, kernels and boot code. It is for anything with a chip in it, from a kettle to a drone on Mars, where nobody can attach a debugger after launch.

This program flips the red LED of an Adafruit Feather STM32F405 every 500 ms.

```ves title=src/main.ves
reactor Blinky {
    owns led: Pin = Board::led
    var lit: bool = false

    on every 500ms {
        when lit {
            true -> GPIO::low(led)
            false -> GPIO::high(led)
        }
        lit = not lit
    }
}
```

There is no clock setup, no pin register and no main loop. The board module names the pin, the build turns on what the program uses, and the `on every` line is the schedule.

## What the build checks

A Ves build works out facts about the program and stops when one does not hold.

- Every number has a range. A sum that may not fit its type stops the build, and the message gives the range.
- Every peripheral, buffer and pin has one owner. Two pieces of code can't hold the same UART.
- Every branch covers every value. A `when` with a case missing names the case.
- Every wait on hardware has a limit in cycles.
- Cycles, stack and bytes are [limits](proofs.html#limits) you write beside the code, and a change that goes over one stops the build.

## The three marks

Three marks carry every contract in Ves. You will meet them on types, functions and reactors.

| Mark | Meaning | Example |
|---|---|---|
| `?` | This must hold. | `type Speed: u16 ? 0..4000` |
| `!` | The function promises this about its result. | `scale(level: Percent, full: u16) = u16 ! 0..full` |
| `$` | How this is built, placed and checked. | `$ { region iram }` |

## State of the compiler

This guide is for version 6. Its compiler is written in Ves and builds itself. Today it builds programs for Linux on x86-64, Arm and RISC-V.

It builds TODAY_BUILDS of the listings here, and it refuses TODAY_STOPS of the ones that must not build, with the same error on the same line. The rest need a device or a pool that it doesn't have yet, or a definition from another chapter. They follow the version 6 reference.

## Reading order

The Start and Language chapters go in order, and each uses what the ones before it covered. The Hardware chapters can be read as you need them. The Reference lists every keyword, operator, claim and error code on one page each.
