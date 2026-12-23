# Commands
> Every command of the tool, the debugger and how to read an error.

## The tool

These work today. Leave the folder out to use the one you're in.

| Command | What it does |
|---|---|
| `ves check blinky` | Finds types and proofs. Writes no code. |
| `ves build blinky` | Writes the program to `blinky/build/program`. |
| `ves run hello` | Builds a Linux program and starts it. A program for the Feather runs in the emulator QEMU, and one for the Pico 2 goes onto the board. |
| `ves put blinky` | Copies a program to a Pico 2 over USB, as [The first ten minutes](start.html) shows for `ves run`. |
| `ves listen` | Shows the log of the program on a Pico 2, and sends it what you type. |
| `ves fmt blinky` | Writes each file in the one layout Ves has. `ves fmt -` does the same for its input. |
| `ves show hex hex_digit` | Prints the intermediate code of a function. |
| `ves show rows hex --function hex_digit` | Prints each `when` of a function and the values its last row takes. |
| `ves show stack hex --function hex_digit` | Prints the deepest way down from a function, with the bytes each one holds. |
| `ves show layout console --function start_usart` | Prints where each field lies in the types a function works with. |
| `ves value limits.ves` | Prints the values of a file as JSON. `limit: u16 = 1000` gives `{"limit":1000}`. |
| `ves report blinky` | Prints memory, stack, and the bytes and cycles of each function. |
| `ves new blinky FeatherF405` | Makes a project that builds at once. |
| `ves explain V0302` | Says what an error code means. |
| `ves serve` | Answers an editor. |

Add `all` after a command to see every error. Without it you get the first ones.

`ves run` keeps its build for the emulator in `build/emulated`, and leaves `build/program` for your board as it is.

These are on the way:

| Command | What it will do |
|---|---|
| `ves test` | Run tests on this machine in simulated time. |
| `ves costs` | Write measured cycles, stack, bytes and energy into `$` blocks. |
| `ves debug` | Open the debugger on the board. |
| `ves trace` | Record timestamped inputs from a board. |
| `ves replay crash.bin` | Run a trace or a crash record again on this machine. |
| `ves import STM32F405.svd` | Write a chip module from an SVD file. |
| `ves export Packet elixir` | Write a decoder for a layout in Elixir, Python, C or Wireshark. |
| `ves report --since last` | Print what changed since the last build. |

## The debugger

The debugger is on the way too. `ves debug` will show the state of each reactor, the messages in its ports, the DMA tokens it holds and the most stack it has used. A breakpoint can stop on a reaction, a row of a `when` or a write to a register field.

`h` prints the documentation of a module, and the live state of a device:

```text
ves-d> h Sensors::Analog

Sensors::Analog
Reads analog inputs through ADC1, one channel at a time.

Types
  Channel      u8 ? 0..15
               An ADC1 input pin. The F405 has 16 external channels.
```

## Logs

`Log::info("speed {speed}")` may stand anywhere, in a pure function too. The text is stored in flash with your code.

## Reading an error

An error gives its code, the place, the cause, and the range of each value it names with the line that range came from. Many give a fix in a `help` line, and `ves explain` has one for almost every code.

```out
error[V0501]: later - earlier may not fit in u8
at src/main.ves:8
    gap(earlier: u8, later: u8) = u8 -> later - earlier
                                        ^^^^^^^^^^^^^^^
later - earlier is -255..255, from u8 minus u8 on line 8.
The result of gap holds 0..255, from its type u8 on line 8.
help: later -| earlier stops at 0
help: split it with when later >= earlier, whose row true has no number below 0
```

[Error codes](errors.html) lists all of them.
