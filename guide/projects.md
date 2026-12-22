# Projects
> The folder layout, the project file that replaces the linker script and startup code, and the commands.

## Files

A project is a folder with `build.ves` and a folder `src`.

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
iram: Region = Region { start = 0x2001_C000, size = 12KiB }
noinit: Region = Region { start = 0x2001_F000, size = 4KiB }
ccm: Region = Region { start = 0x1000_0000, size = 64KiB }
scratch: Allocator = Allocator { region = sram, size = 16KiB }

build: Project = Project {
    entry = "src/main.ves",
    board = FeatherF405,
    silicon = RevisionY,
    image = Image { format = MCUboot, signed = true, region = flash },
    regions = [flash, sram, iram, noinit, ccm],
    energy = "boards/stm32f405.energy",
    power = Power { energy = 40uJ, period = 1ms },
    proof = Timing,
    faults = Restart { limit = 3, within = 1s, then = ResetBoard },
    watchdog = Watchdog { period = 50ms, requires = [Link, Motor] },
    cores = [CoreAssignment { index = 0, reactors = [Link, Motor] }],
}
```

| Field | What it sets |
|---|---|
| `entry` | The file that holds the reactors. |
| `board` | The board module. The board names its chip, so the target follows. |
| `target` | Takes the place of `board` for a bare core such as `CortexM4`, or for `LinuxX86_64`. |
| `silicon` | The revision of the chip, which picks its errata. |
| `image` | The file format, whether it is signed, and the region it must fit. |
| `regions` | The memory code may use. Two regions that overlap stop the build. |
| `energy`, `power` | The energy model of the board and the energy allowed in each period. |
| `proof` | How far the build must prove. See [Proof levels](proofs.html). |
| `faults` | What happens when a reactor breaks a rule. |
| `watchdog` | The reactors that must each run within the period. With no line here the watchdog stays off. |
| `cores` | Which core runs each reactor. With no line here every reactor runs on core 0. |

The names in `build.ves` are visible in every file, so a function can say `region iram` and a reactor can own `flash`.

## Commands

```sh
ves check blinky
ves build blinky
ves run hello
```

`ves check` finds types and proofs and writes no code. `ves build` writes the program to `blinky/build/program`. `ves run` builds a Linux program and starts it. Leave the folder out to use the one you're in. [Commands](commands.html) lists the rest.
