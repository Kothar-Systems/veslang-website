# Introduction
> What Ves is for, how a program is put together, and how to read this guide.

Ves is a language for firmware, drivers, kernels and boot code. It is being built to write the firmware of sensors, drones and robots that explore other planets, where nobody can attach a debugger after launch.

This program flips the red LED of an Adafruit Feather STM32F405 every 500 ms.

```ves title=src/main.ves
reactor Blinky {
    owns led: Pin = Board::led
    var lit: bool = false

    on every 500ms {
        when lit {
            true -> Gpio::low(led)
            false -> Gpio::high(led)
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
- Cycles, stack, bytes and energy are limits you write beside the code, and a change that goes over one fails.

## The three marks

Three marks carry every contract in Ves. You will meet them on types, functions and reactors.

| Mark | Meaning | Example |
|---|---|---|
| `?` | This must hold. | `type Speed: u16 ? 0..4000` |
| `!` | The function promises this about its result. | `scale(level: Percent, full: u16) = u16 ! 0..full` |
| `$` | How this is built, placed and checked. | `$ { region iram }` |

## State of the compiler

This guide describes version 6 of the language. The compiler builds an earlier syntax today, and its front end is being rewritten to take version 6. The back ends that write machine code for each [target](../targets.html) stay as they are.

No listing in this guide has been through a compiler yet. Each follows the version 6 reference, and the listings marked with an error code are the ones the compiler must refuse.

## Reading order

The Start and Language chapters go in order, and each uses what the ones before it covered. The Hardware chapters can be read as you need them. The Reference lists every keyword, operator, claim and error code on one page each.
