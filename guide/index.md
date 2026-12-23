# Introduction
> What Ves is for, how a program is put together, and how to read this guide.

Ves is a language for firmware, the programs inside things with a chip. It suits drivers, kernels and boot code too.

You can't download it yet. [Kothar Systems](https://github.com/Kothar-Systems) makes it, there's no release, and the compiler is closed source for now. [Ask us on GitHub](https://github.com/Kothar-Systems/veslang-website/issues) if you have a question. This guide has the whole language, so you can read it and judge it.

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
- Every peripheral, buffer and pin has one owner. Another reactor can't own the same UART or write to it.
- Every branch covers every value. A `when` with a case missing names the case.
- Every wait on hardware has a limit in cycles.
- Cycles, stack and bytes are [limits](proofs.html#limits) you write beside the code, and a change that goes over one stops the build.

## The three marks

Every contract in Ves is written with one of three marks. You will meet them on types, functions and reactors.

| Mark | Meaning | Example |
|---|---|---|
| `?` | This must hold. | `type Speed: u16 ? 0..4000` |
| `!` | The function promises this about its result. | `scale(level: Percent, full: u16) = u16 ! 0..full` |
| `$` | How this is built, placed and checked. | `$ { region iram }` |

## State of the compiler

This guide is for version 6. Its compiler is written in Ves and builds itself. Today it builds programs for Linux on x86-64, Arm and RISC-V, and for two boards, the Feather STM32F405 and the Raspberry Pi Pico 2. It also builds for the RISC-V machine `virt` of the emulator QEMU. Nobody has run one on a physical board yet.

It builds TODAY_BUILDS of the listings here, and it refuses TODAY_STOPS of the ones that must not build, with the same error on the same line. One needs an x86 processor with no operating system, which has no target yet, and it says so.

## Reading order

[The first ten minutes](start.html) goes from an empty folder to a light on a board. [Best features](best.html) shows what sets Ves apart, and [Reading Ves](reading.html) explains the signs. The Start and Language chapters go in order, and each uses what the ones before it covered. The Hardware chapters can be read as you need them. [The standard library](library.html) has one page with all its parts. The Reference lists every keyword, operator, claim and error code on one page each.

To try a listing, type `ves new try FeatherF405` and put the listing in `try/src/main.ves`, in place of what is there. `ves build try` builds it. A listing that says it goes on from another one goes below that one in the same file. A listing that starts with `module` goes in the file named above it. A line under a listing says when it needs another project.

The listings under "What goes wrong in C" are cut from longer programs, so some of them don't build alone. The whole programs are [on GitHub](https://github.com/kothar-systems/veslang-website/tree/main/cases).
