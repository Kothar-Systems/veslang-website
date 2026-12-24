# Commands
> Every command of the tool, the debugger and how to read an error.

## The tool

These work today. Leave the folder out to use the one you're in.

| Command | What it does |
|---|---|
| `ves check blinky` | Finds types and proofs. Writes no code. |
| `ves build blinky` | Writes the program to `blinky/build/program`. |
| `ves run hello` | Builds a Linux program and starts it. A program for the Feather, a PC or a RISC-V board runs in the emulator QEMU, and one for a Pico or a Pico 2 goes onto the board. |
| `ves run system --disk disk` | Gives a [PC in the emulator](kernel-disk.html) a disk, from an image or a folder. |
| `ves run system --uefi` | Starts it through the firmware of a PC. |
| `ves put blinky` | Copies a program to a Pico 2 or a Pico over USB, as [The first ten minutes](start.html) shows for `ves run`. |
| `ves listen` | Shows the log of the program on a Pico 2 or a Pico, and sends it what you type. |
| `ves test brake` | Runs the [tests](tests.html) of a project. |
| `ves trace turns` | Runs a program and keeps all it reads. See [recording a run](#recording-a-run). |
| `ves replay turns` | Runs it again with the same input. |
| `ves debug brake` | Runs a program one statement at a time. See [the debugger](#the-debugger). |
| `ves fmt blinky` | Writes each file in the one layout Ves has. `ves fmt -` does the same for its input. |
| `ves fmt --check blinky` | Names the files that `ves fmt` would change, and changes none. |
| `ves show ir hex --function hex_digit` | Prints the code between source and machine code, with the range of each value. |
| `ves show rows hex --function hex_digit` | Prints each `when` of a function and the values its last row takes. |
| `ves show stack hex --function hex_digit` | Prints the deepest way down from a function, with the bytes each one holds. |
| `ves show layout console --function start_usart` | Prints where each field lies in the types a function works with. |
| `ves value limits.ves` | Prints the values of a file as JSON. `limit: u16 = 1000` gives `{"limit":1000}`. |
| `ves report blinky` | Prints memory, stack, and the bytes and cycles of each function. |
| `ves new blinky FeatherF405` | Makes a project that builds at once. Its `.gitignore` leaves out the folder `build`. |
| `ves translate firmware` | Writes the C files of a folder in Ves, and compares both. See [Firmware in C](translate.html). |
| `ves journals governor` | Keeps the fields of each [journal](journals.html) in `journals.txt`, so that a later version can read it. |
| `ves explain V0302` | Says what an error code means. |
| `ves serve` | Answers an editor. |
| `ves version` | Names the compiler you have. |

Add `all` after a command to see every error. Without it you get the first ones.

`ves run` keeps its build for the emulator in `build/emulated`, and leaves `build/program` for your board as it is.

These are on the way:

| Command | What it will do |
|---|---|
| `ves costs` | Write measured cycles, stack, bytes and energy into `$` blocks. |
| `ves import STM32F405.svd` | Write a chip module from an SVD file. |
| `ves export Packet elixir` | Write a decoder for a layout in Elixir, Python, C or Wireshark. |
| `ves report --since last` | Print what changed since the last build. |

## The debugger

It works for programs on Linux, and in the emulator for the Feather, a PC and a RISC-V board. It can't hold a program on a physical board yet.

`ves debug` builds a program and holds it before its first statement. Here it goes through the brake program of [Tests](tests.html):

```text
$ ves debug brake
src/main.ves:7 in Main on start
            Linux::write(out, 0x30 + Pressure::step(200) / 26)
At 57.315 us, 57.315 us after it went on.
> stop step
Holds at src/pressure.ves:5
            when pedal > 20 {
> go
src/pressure.ves:5 in Pressure::step
            when pedal > 20 {
At 83.183 us, 25.868 us after it went on.
> names
  pedal: u8 = 200
> next
src/pressure.ves:6 in Pressure::step
                true -> min(pedal - 20, greatest)
At 139.587 us, 56.404 us after it went on.
> calls
* Pressure::step at src/pressure.ves:6
  Main on start at src/main.ves:7
> go
6
The program ended with 0.
```

| Command | What it does |
|---|---|
| `go` | Goes on to a stop line, a fault or the end. |
| `next` | Goes to the next statement. `into` goes into a call, and `out` leaves it. |
| `stop 12` | Holds at line 12. `stop step` holds at a function, and `stop 12 when pedal > 100` only where that is true. |
| `names` | Lists the names of the function with their values. |
| `values` | Lists what the reactors keep between reactions. |
| `calls` | Lists the calls that lead here. |

`ves debug system --disk disk --uefi` takes the same words as `ves run`. A Pico or a Pico 2 needs a debug server in between, and so far we've only tried that with a simulated one.

## Recording a run

A bug that shows up once in a hundred runs is hard to catch. `ves trace` keeps everything a program reads: the keyboard, files, connections and the clock. This one reads turns per minute:

```ves title=src/main.ves
reactor Main {
    owns keyboard: Stdin = stdin

    on start {
        var line: Bounded<u8, 32> = Bounded()

        for _ in 1..3 {
            when Linux::read_line(keyboard, line) {
                Ended -> Linux::exit(0)
                _ -> none
            }

            when Text::read_number(line, 0) {
                Some(speed) if speed > 0 and speed <= 4000 -> {
                    time: u16 = 60_000 / speed
                    Log::info("one turn takes {time} ms")
                }
                _ -> Log::info("no speed")
            }

            Bounded::clear(line)
        }

        Linux::exit(0)
    }
}
```

```text
$ ves trace turns
400
one turn takes 150 ms
fast
no speed
1200
one turn takes 50 ms
14 inputs and 10 outputs in 0.023117011 s, kept in build/program.trace
```

`ves replay` runs it again with the same input. It opens no file and no connection. Change the program first, and it names the first line that comes out differently. Here the limit went from 4000 down to 1000:

```text
$ ves replay turns
The output differs from the trace, first at 0.022963146 s, line 24:
  in the trace  "one turn takes "
  this time     "no speed"
```

`ves replay turns --debug` goes through the run in the debugger. Both commands work for programs on Linux, and not yet for a physical board.

## Logs

`Log::info("speed {speed}")` may stand anywhere, in a pure function too. It writes numbers and truth values, and a `bool` comes out as 1 or 0. For a choice, write a line in each row of a `when`. The text is stored in flash with your code. On Linux the lines go to standard error, on a Pico 2 over the USB cable, and on the Feather to a debugger that listens.

## Reading an error

An error gives its code, the place, the cause, and what each value it names can be. A `help` line says what the code could become, and the lines below it hold that code. Where there's a choice you get two opposites: one keeps the function as it is, and the other changes its type. `ves explain` has more on almost every code.

```out
error[V0501]: later - earlier may not fit in u8
at src/main.ves:8
    gap(earlier: u8, later: u8) = u8 -> later - earlier
                                        ^^^^^^^^^^^^^^^
later - earlier can be anything from -255 to 255.
The result of gap is a u8, which goes from 0 to 255.
For example, later = 0 and earlier = 255 give -255.
help: gap stays a u8, and stops at 0
    later -| earlier
help: gap gives a type that goes below 0
    gap(earlier: u8, later: u8) = i16
```

[Error codes](errors.html) lists all of them.
