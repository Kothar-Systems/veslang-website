# A console
> Type commands to your system, read the clock, and go on after a fault.

The first serial port of a PC carries the log, and it brings back what you type. This page adds a console with five commands to the project from [the page before](kernel.html).

## The files

`build.ves` gets two additions. `hole` names the first page of memory, which no map holds, so that one command can break a rule. `faults` says that a reactor starts again after a fault, up to 10 times a second:

```ves project=system/console file=programs/system/console/build.ves title=build.ves mark=3,8,10
```

`src/commands.ves` turns a line into a command:

```ves project=system/console file=programs/system/console/commands.ves title=src/commands.ves
```

`src/main.ves` holds the reactor:

```ves project=system/console file=programs/system/console/main.ves title=src/main.ves
```

## Try it

`ves run`, then type:

```out
ready, type help
help
help, memory, time, crash, off
memory
127 MiB are free
time
up for 9 s
crash
the core stopped at 0x02001301
ready, type help
off
```

## How it works

`Serial::listen` lets the port ask for an interrupt for each letter. `on interrupt serial0` then takes the letters out, and `Text::receive` answers `true` when a line is whole. That reaction only collects. The work happens in `on every 10ms`, so letters still come in while a command runs.

`priority 4` makes the interrupt more urgent than a timer without a number. [Priority and deadlines](reactors.html#priority-and-deadlines) has the rules. Other lines have names too, such as `keyboard`, `mouse`, `clock_calendar` and `disk_0`, and the module `Lines` lists them.

`Bare::time_now` counts nanoseconds from the start.

## A fault

`crash` writes to address 16. No page is there, so the processor refuses. Ves prints the place in the code, throws away what the reaction changed, and starts the reactor again with `on start`. `asked` still holds the command from before, so `on start` empties it. Without that line the system would crash again and again, until `faults` ends it.

## On RISC-V

`src` stays as it is. Only `build.ves` names other places in memory:

```ves project=system/riscv file=programs/system/riscv/build.ves title=build.ves
```
