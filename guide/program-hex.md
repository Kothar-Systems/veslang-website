# A Linux program
> The same language as a process on x86-64 Linux.

`target = LinuxX86_64` builds a program that runs as a process. It has no board and no interrupt lines. `ves new hex` makes a project for one, and these are its two files. The target gives `stdout` and the `Linux` module.

```ves file=hex.ves title=src/main.ves
```

```ves title=build.ves
build: Project = Project {
    entry = "src/main.ves",
    target = LinuxX86_64,
    image = Image { format = ELF },
    proof = Contracts,
    faults = Restart { limit = 3, within = 1s, then = Exit },
}
```

`ves run` prints:

```text
0000000000001234
```

It writes no line end, so your prompt stands on the same line.

`hex_digit` needs a value of 15 or less, and `nibble_at` ends with `& 0x0F`, so the rule holds at the call. Each row of the `when` has a result that fits a `u8`.

`Linux::exit(0)` ends the process. A program without it waits for its next timer, as a board does.

The kernel may stop a process at any time, so the highest level a Linux program can reach is `Contracts`. An instruction that only a kernel may run, such as `X86::outb`, stops the build with [V1203](errors.html#V1203).
