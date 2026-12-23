# A first program
> A light on a Pico 2, Blinky line by line, then a program that echoes a serial port.

## A light on a Pico 2

On a Linux PC, three commands take you to a blinking light on a Raspberry Pi Pico 2:

```sh
ves new blinky Pico2
cd blinky
ves run
```

`ves run` builds the program and asks you to hold BOOTSEL, plug the board in and let go. Then it copies the program over USB and shows what it writes to its log. A board that already runs a Ves program with a log needs no button.

`ves put` only copies, and `ves listen` only shows the log. We've tried all of this with a simulated Pico 2. No physical board has seen it yet.

## Blinky

The rest of this page uses the Adafruit Feather STM32F405. Type `ves new blinky FeatherF405`. It makes a folder `blinky` with the two files of this page, a small `src/main.ves` and a `build.ves`. Put this in `src/main.ves`:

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

A project needs a `build.ves` beside the `src` folder. `ves new` wrote one, and this one adds what to do after a fault:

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

`ves build` in the folder `blinky` writes the image to `build/program`. When it works it prints a count of functions and operations and the file it made. The image is an ELF file.

With no board you can still start it: `ves run` runs it in the emulator QEMU. Blinky prints nothing there, and Ctrl+C ends it.

To load it on a board, connect an SWD probe to the pads under the Feather and give the file to OpenOCD:

```sh
openocd -f interface/stlink.cfg -f target/stm32f4x.cfg -c "program build/program verify reset exit"
```

Nobody has done this on a physical Feather yet. Don't turn the file into a `.bin` with `objcopy` for the USB loader. The vector table gets lost, and the chip won't start. [Projects](projects.html) explains each line of `build.ves`.

## Echo

This reactor sends back every byte it receives, at 115,200 bits per second. Make a second project for it with `ves new echo FeatherF405`. In `ves run`, what you type goes to the UART, and what comes back is on your screen.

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

`Board::console` is the UART on the RX and TX pins, and `apb1_clock` is the clock that feeds it. Both names come with the board and its chip.

`on start` runs once at boot, and again after the reactor restarts. Assigning a field of `uart` writes the register, at its own width, once and in order.

`on interrupt usart3` runs on that interrupt line. The build makes the vector table from these lines.

`wait uart.status.received within 100 cycles` polls the flag for at most 100 cycles. It gives `Done` when the flag was set and `Late` when the time ran out. A wait with no limit does not exist in Ves.

The register layout says that `data` may be read only after `status.received`. Reading it with no wait stops the build. Put this function below `Echo` to see it:

```ves stop=V0901:1
read_now(change usart: USART in On) = untrusted u8 -> usart.data
```

`change` lets the function use the device and `USART in On` is a UART that is switched on. `untrusted` marks a byte from outside. [Functions](functions.html#passing-a-parameter), [Registers](registers.html#states) and [Outside data](outside-data.html#untrusted-values) explain them.

## Next

[Projects](projects.html) covers the folder a program lives in and the file that replaces the linker script.
