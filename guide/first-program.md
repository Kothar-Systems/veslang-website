# A first program
> Blinky line by line, then a program that echoes a serial port.

## Blinky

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

`reactor Blinky` declares a unit of work with its own state. A program is a set of reactors, and each reacts to time, to an interrupt or to a message.

`owns led: Pin = Board::led` takes the LED pin. Another reactor that owns the pin or writes to it stops the build. `Board` is the board module that the project file picks, so the same program builds for any board that names a `led`.

`var lit: bool = false` is state. A name without `var` never changes.

`on every 500ms` is a reaction. The build turns it into a timer and a schedule. The reactions of one reactor never overlap, so `lit` needs no lock.

`when lit` is the only way to branch. It lists what happens for `true` and for `false`, and leaving one out stops the build.

## The project file

A project needs a `build.ves` beside the `src` folder. This one is enough for Blinky:

```ves title=build.ves
flash: Region = Region { start = 0x0800_0000, size = 1MiB }
sram: Region = Region { start = 0x2000_0000, size = 112KiB }

build: Project = Project {
    entry = "src/main.ves",
    board = FeatherF405,
    regions = [flash, sram],
    proof = Errors,
    faults = Restart { limit = 3, within = 1s, then = ResetBoard },
}
```

`ves build` in that folder writes the image to `build/program`. It's an ELF file. To load it, connect an SWD probe to the pads under the Feather and give the file to OpenOCD:

```sh
openocd -f interface/stlink.cfg -f target/stm32f4x.cfg -c "program build/program verify reset exit"
```

Nobody has done this on a physical Feather yet. Don't turn the file into a `.bin` with `objcopy` for the USB loader. The vector table gets lost, and the chip won't start. [Projects](projects.html) explains each line.

## Echo

This reactor sends back every byte it receives, at 115,200 bits per second.

```ves title=src/main.ves
reactor Echo {
    owns uart: USART = Board::console
    owns clock: Clock = apb1_clock

    on start {
        uart.baud = Clock::hertz(clock) / 115_200
        uart.control.receive = true
        uart.control.transmit = true
        uart.control.receive_interrupt = true
        uart.control.enable = true
    }

    on interrupt usart3 {
        when wait uart.status.received within 100 cycles {
            Done(_) -> uart.outgoing = uart.data
            Late -> Log::warn("no byte")
        }
    }
}
```

`on start` runs once at boot, and again after the reactor restarts. Assigning a field of `uart` writes the register, at its own width, once and in order.

`on interrupt usart3` runs on that interrupt line. The build makes the vector table from these lines.

`wait uart.status.received within 100 cycles` polls the flag for at most 100 cycles. It gives `Done` when the flag was set and `Late` when the time ran out. A wait with no limit does not exist in Ves.

The register layout says that `data` may be read only after `status.received`. Reading it with no wait stops the build:

```ves stop=V0901:1
read_now(change usart: USART in On) = untrusted u8 -> usart.data
```

## Next

[Projects](projects.html) covers the folder a program lives in and the file that replaces the linker script.
