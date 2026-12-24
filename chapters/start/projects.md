# Projects
> The folder layout, the project file that replaces the linker script and startup code, and the commands.

## Files

A project is a folder with `build.ves` and a folder `src`. The field `folders` can name others.

```text
blinky/
    build.ves
    src/
        main.ves
        format/
            hex.ves
```

`src/main.ves` is the entry file. Its reactors sit at the top level. Every other file holds one module named for its path, so `src/format/hex.ves` holds `Format::Hex`. [Modules](modules.html) covers them.

## The project file

`build.ves` is written in Ves. It names the memory of the board, the board itself, the image to write and how much the build must prove.

```ves title=build.ves
flash: Region = Region { start = 0x0800_0000, size = 1MiB }
sram: Region = Region { start = 0x2000_0000, size = 112KiB }
ccm: Region = Region { start = 0x1000_0000, size = 64KiB }
scratch: Allocator = Allocator { region = sram, size = 16KiB }

build: Project = Project {
    entry = "src/main.ves",
    board = FeatherF405,
    image = Image { format = ELF },
    regions = [flash, sram, ccm],
    proof = Errors,
    faults = Restart { limit = 3, within = 1s, then = ResetBoard },
    cores = [CoreAssignment { index = 0, reactors = [Blinky] }],
}
```

| Field | What it sets |
|---|---|
| `entry` | The file that holds the reactors. |
| `folders` | The source folders, as in `folders = ["app", "parts"]`. Without it `src` is the only one. |
| `board` | The board module. The board names its chip, so the target follows. |
| `target` | Takes the place of `board` for a bare core such as `CortexM4`, or for `LinuxX86_64`. |
| `image` | The file format. ELF is the only one so far, and the default. A build for a Pico or a Pico 2 also writes `build/program.uf2`, which goes on the board over USB. |
| `regions` | The memory code may use. Two regions that overlap stop the build. |
| `proof` | How far the build must check. See [Proof levels](proofs.html). |
| `faults` | What happens when a reactor breaks a rule. |
| `code` | `Fast` or `Small`. Without it the build spends bytes on speed: it repeats short loops and puts small functions in place of their calls. With `code = Small` the program for [an SD card](cards.html) takes 19,984 bytes of flash, and 20,680 without. |
| `cores` | Which core runs each reactor. It takes only core 0 so far, so the second core of the Pico 2 stays idle. |

`watchdog = Watchdog { period = 1s, requires = [Blinky] }` resets the board when a reactor stops running. The reactor needs an `on every` with a shorter period, or the build stops with [V1606](errors.html#V1606). `energy` and `power` set a power budget and need the energy file of your board. `silicon` picks the errata of a chip revision, and it stops the build until a chip module has some.

The names in `build.ves` are visible in every file, so a function can say `region iram` and a reactor can own `flash`.

## Commands

```sh
ves check blinky
ves build blinky
ves new hello
ves run hello
```

`ves check` finds types and proofs and writes no code. `ves build` writes the program to `blinky/build/program`. `ves new hello` makes a program for this computer, since it names no board. A program for a PC with no operating system starts with [`ves new system QemuPC`](kernel.html). `ves run` builds a program and starts it. A program for the Feather starts on your computer, and one for a Pico or a Pico 2 [goes onto the board](start.html#run-it). Leave the folder out to use the one you're in. [Commands](commands.html) lists the rest.
