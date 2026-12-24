# Chips and boards
> Where device names come from, naming your own wiring, and a chip with no chip module.

## The chip module

A chip module holds a layout for each kind of device, a placement for each device, every pin, every interrupt line, every DMA stream and the clock bit that powers each device. The library has one for the STM32F405, one for the RP2350 of the Pico 2 and one for the RP2040 of the first Pico. Their names, such as `usart1`, `pc1` and `dma2_stream5`, are visible in every file.

A Ves program runs the STM32F405 at 16 MHz, its speed after a reset. There's no way to set 168 MHz yet. `Clock::hertz` gives the speed of a clock. `ves import` will write a chip module from the SVD file of a chip maker, and it isn't there yet.

## The board module

A board module names what is wired to what. This is part of the one for the Feather, which comes with the library:

```ves
module Boards::FeatherF405 {
    @doc """
    The red LED beside the USB socket.
    """
    led: Pin = pc1 $ {
        public
        output
    }

    @doc """
    The TX and RX pins, wired to USART3.
    """
    console: USART = usart3 $ {
        public
        pins pb10, pb11
    }
}
```

`build.ves` picks the board with `board = FeatherF405`, and code reaches it as `Board`. A program that uses `Board::led` builds for every board that names a `led`.

The library has the boards `FeatherF405`, `Pico2` and `Pico`. Four more are virtual, for work without a board: `QemuVirt` and `QemuVirt64` with a RISC-V core, `QemuMicrobit` with a Cortex-M0, and `QemuPC` for [a PC without a system](kernel.html).

At boot, before any `on start` runs, the build turns on the clock of each device the program uses, sets the mode of each pin and joins each pin to its device. No program writes a clock or pin register.

## The pins of the Feather

The code uses the names of the chip, and the board has other names printed on it. This is [Adafruit's list](https://learn.adafruit.com/adafruit-stm32f405-feather-express/pinouts):

| On the board | In Ves |
|---|---|
| RX, TX | `pb11`, `pb10` |
| SDA, SCL | `pb7`, `pb6` |
| 5, 6 | `pc7`, `pc6` |
| 9, 10 | `pb8`, `pb9` |
| 11, 12, 13 | `pc3`, `pc2`, `pc1` |
| SCK, MISO, MOSI | `pb13`, `pb14`, `pb15` |
| A0 to A3 | `pa4`, `pa5`, `pa6`, `pa7` |
| A4, A5 | `pc4`, `pc5` |

Pin 13 is also the red LED.

## The first Raspberry Pi Pico

`ves new blinky Pico` makes a project for it, and `ves run` copies the program onto the board and shows its log. It has run in our simulator of the chip, and on no physical Pico yet.

Most programs for the Pico 2 build for it once `build.ves` names the board `Pico`, 2 MiB of flash and 256 KiB of memory. Its core is a Cortex-M0+, which has fewer instructions, so some things differ:

| On the Pico | What it means |
|---|---|
| Floats, division and products of 64 bits | The library works them out, so they take longer. |
| Limits on cycles and energy, and deadlines | The build doesn't know the cycles of this core yet, so they stop it with [V0420](errors.html#V0420), [V0426](errors.html#V0426) and [V0427](errors.html#V0427). Limits on stack and size work. |
| `vectorized` | The core has no vector instructions, so it stops the build with [V0421](errors.html#V0421). |
| Priorities | The core has 4 of them, so interrupts and timers with five different ones stop the build with [V1514](errors.html#V1514). |

On a Pico W the light hangs on the radio chip, so Blinky leaves it dark.

## Your own wiring

A program names extra wiring the same way.

```ves
radio: USART = usart1 $ {
    pins pb6, pb7
}

motor_pwm: PWM = pwm1 $ {
    pins pa8
}

tach_pin: Pin = pa0 $ {
    input
    interrupt tach rising
}
```

Each pin needs a mode such as `input` or `output`, and each serial port, bus and PWM needs its pins, or the build stops with [V0915](errors.html#V0915). `interrupt tach rising` names an interrupt line called `tach` for the rising edges of `pa0`. A reaction then says `on interrupt tach`. A register block that the chip module leaves out gets a [layout](registers.html) and an address of your own. The build turns on no clock for it, so your program has to. There's no pull-up setting yet. An input of a Pico or a Pico 2 has its pull-up on, and one of the Feather has none, so a button there needs its own resistor.

## A board of your own

Describe your board once, and every program for it uses the same names. Write `board = Rover` in `build.ves`, and put the module in `src/boards/rover.ves`:

```ves project=rover file=programs/rover/boards/rover.ves title=src/boards/rover.ves
```

`use Chips::RP2350` picks the chip. `last_pin` is the last pin that its package has, and the build refuses a higher one. `fault low` turns the motor off when a program fails.

```ves project=rover file=programs/rover/main.ves title=src/main.ves
```

## A chip with no chip module

A project for a chip with no SVD file names a core in `build.ves` in place of a board, as `target = CortexM4`. It writes its own layouts, places them, and turns on its own clocks and pins. This is Blinky written that way, for the red LED of the Feather on pin 1 of port C.

```ves title=src/main.ves
type Ahb1Clocks: layout {
    gpio_c: bool at bit 2
}

type Clocks: layout {
    ahb1: Ahb1Clocks at byte 48
}

type PinMode: choice -> u8 {
    Input = 0
    Output = 1
    Alternate = 2
    Analog = 3
}

type Pins: layout {
    pin1_mode: PinMode at bit 2 width 2
    output_levels: u16 at byte 20
}

clocks: Clocks at 0x4002_3800
port_c: Pins at 0x4002_0800

reactor Blinky {
    owns enables: Clocks = clocks
    owns port: Pins = port_c

    on start {
        enables.ahb1.gpio_c = true
        port.pin1_mode = Output
    }

    on every 500ms {
        port.output_levels = port.output_levels ^ 0x0002
    }
}
```

`clocks: Clocks at 0x4002_3800` is a placement. It puts a layout at an address and makes the one name that can reach it.
