# Commands
> Every command of the tool, the debugger and how to read an error.

## The tool

| Command | What it does |
|---|---|
| `ves new blinky` | Makes a project folder. |
| `ves check` | Finds types and proofs. Writes no code. |
| `ves build` | Writes the image and the report. |
| `ves run` | Flashes the board and attaches to its log. |
| `ves test` | Runs tests on this machine in simulated time. |
| `ves costs` | Writes measured cycles, stack, bytes and energy into `$` blocks. |
| `ves debug` | Opens the debugger on the board. |
| `ves trace` | Records timestamped inputs from a board. |
| `ves replay crash.bin` | Runs a trace or a crash record again on this machine. |
| `ves show ir --function severity` | Prints the tree, the IR, the machine code, a layout or a stack. |
| `ves explain V0302` | Explains an error code. |
| `ves fmt` | Writes each file in the one layout Ves has. |
| `ves import STM32F405.svd` | Writes a chip module from an SVD file. |
| `ves export Packet elixir` | Writes a decoder for a layout in Elixir, Python, C or Wireshark. |
| `ves report --since last` | Prints what changed since the last build. |

Every command prints plain text, and JSON with `--json`.

## The debugger

`ves debug` shows the state of each reactor, the messages in its ports, the DMA tokens it holds and the most stack it has used. A breakpoint can stop on a reaction, a row of a `when` or a write to a register field.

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

`Log::info("speed {speed}")` may stand anywhere, in a pure function too. The text stays out of flash. Only a number for the line and the raw bytes of `speed` leave the chip, and the tool on your machine puts them back together.

## Reading an error

An error gives its code, the place, the cause, the range of each value it names and where that range came from, and at least one fix.

```out
error[V0501]: later - earlier may not fit in u8
at src/main.ves:8
    gap(earlier: u8, later: u8) = u8 -> later - earlier
                                        ^^^^^^^^^^^^^^^
later - earlier is -255..255, from u8 minus u8 on line 8.
The result of gap holds 0..255, from its type u8 on line 8.
help: split it with when later >= earlier
help: later -| earlier stops at 0
```

[Error codes](errors.html) lists all of them.
