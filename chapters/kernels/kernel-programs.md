# Programs and system calls
> Run programs that the system doesn't trust, each in memory of its own.

A program of a user reaches only the pages in its map. When it needs anything else, it asks the system with a system call. When it breaks a rule or runs too long, the system stops it and goes on.

## The files

`src/programs.ves` is new. It loads a program, runs it and answers its calls:

```ves project=system/programs file=programs/system/programs/programs.ves title=src/programs.ves
```

`src/system_memory.ves` gets a second map. It holds what the system itself needs while a program runs:

```ves project=system/programs file=programs/system/programs/system_memory.ves title=src/system_memory.ves mark=16,18,51,52,53,55,56,57,58,59,61,62,63
```

`src/commands.ves` gets the command `run`:

```ves project=system/programs file=programs/system/programs/commands.ves title=src/commands.ves mark=15,34
```

`src/main.ves` has a second reactor now. `Ticker` interrupts the program 100 times a second:

```ves project=system/programs file=programs/system/programs/main.ves title=src/main.ves mark=5,6,23,24,25,27,28,29,31,32,33,35,36,37,38,39,40,41,42,43,44,54,55,56,104,105,106,113,114,116,117,118,119,120
```

## Make three programs

`ves new` without a board makes a program for Linux. It uses two system calls, `write` and `exit_group`, and your system answers both. So the program runs there as it is:

```sh
cd ..
ves new hello
ves build hello
```

In the editor, the board "This computer" under "New project" makes the same program.

The second program never ends. Make it with `ves new count`, and put this in its `src/main.ves`:

```ves project=system/count file=programs/system/count/main.ves title=src/main.ves
```

The third one writes into the memory of the system. Ves refuses to write to an address that belongs to no region, so this takes an [assembly block](cpu.html). Make it with `ves new break`:

```ves project=system/break file=programs/system/break/main.ves title=src/main.ves
```

## Run them

Build all three and put them in one folder. `--disk` takes a folder as well as an image:

```sh
ves build count
ves build break
mkdir disk
cp hello/build/program disk/hello
cp count/build/program disk/count
cp break/build/program disk/break
ves run system --disk disk
```

```out
the disk is there
ready, type help
run hello
Hello from Ves.
the program ended
run break
I write into the system.
the processor stopped it with exception 14
run count
I count for ever.
the program took too long
memory
27500 frames of 4 KiB are free
off
```

Exception 14 is a page that the program may not use. Exception 13 is an instruction that only the system may run.

What the system writes is gone when it ends, and the folder stays as it is. An image keeps it.

Take the files that `ves build` makes. The system reads at most 64 KiB of a file, and a program that the editor built for `F5` can be larger than that.

## From the editor

The editor builds and starts the project that is open. The terminal copies programs to the disk. Press `` Ctrl+` `` to open it in the folder of the project, here in `hello`:

```sh
ves build
mkdir -p ../disk
cp build/program ../disk/hello
```

Do the same in `count` and `break`. Then open `system`, choose "Program arguments" under Debug, and type `--disk ../disk`. `F5` starts the system with that disk.

## How it works

`UserSpace::load` reads the file, takes frames for each part of the program and maps them. `UserSpace::add` does the same for the stack. `UserSpace::empty` gives all of them back before the next program.

`UserMode::run` enters the program and comes back with a reason:

| Reason | What it means |
|---|---|
| `Asks` | The program made a system call. `UserMode::call_of` reads it, and `UserMode::answer` gives the result. |
| `Paused` | `UserMode::pause` ran, and the program can go on where it was. |
| `Broke(fault)` | The program did what it may not, and it can't go on. |

Run programs from a timer or an interrupt, as `on every 10ms` does here. During `on start` no interrupt comes, so nothing could stop a program that never ends.

## Never trust an address

The program chooses the numbers in a system call. It could name an address inside the system, and hope that the system prints what lies there. So the values of a call are [`untrusted`](outside-data.html), and `UserMemory::read_into` looks up every page in the map of the program. It answers `false` for a page that the program may not read.

## What it doesn't do

- One program runs at a time.
- It takes programs with fixed addresses, as `ves build` makes them. It loads no shared libraries.
- `UserMode`, `Pages` and `ATADisk` are for the PC. RISC-V has nothing like them in the library yet.

[Kernel calls](calls-kernels.html) lists every call of these modules.
