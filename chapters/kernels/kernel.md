# A program without a system
> Start a program of your own on a PC, with no operating system below it.

These six pages build a small system for a PC: a console, a map of memory, files on a disk, and programs in memory of their own. Each page prints every file it needs, so you can copy them and go on from there. The last page has the parts of a boot loader, for you to put together.

It all runs in the emulator QEMU, which you install first. On Debian and Ubuntu:

```sh
sudo apt install qemu-system-x86 ovmf dosfstools
```

On Fedora:

```sh
sudo dnf install qemu-system-x86 edk2-ovmf dosfstools
```

`ovmf` is firmware with UEFI for the emulator, and `dosfstools` has the command that formats a disk. Nobody has run these programs on a physical PC yet.

## Make the project

```sh
ves new system QemuPC
cd system
ves run
```

The new program prints `light 1` and `light 0` in turn. Ctrl+C ends it.

`build.ves` says where the program lies in memory. The code goes to `flash`, and the values and the stack go to `sram`. A PC has no flash, so both are RAM, 32 MiB up, where the firmware leaves room:

```ves project=system/start file=programs/system/start/build.ves title=build.ves
```

## Ask which memory is there

Put this in `src/main.ves`:

```ves project=system/start file=programs/system/start/main.ves title=src/main.ves
```

`ves run` starts it and ends with it:

```out
the system is up
127 MiB are free
```

The firmware of a PC keeps a list of the memory it found. `Firmware::range` reads it, one stretch at a time. After a start from UEFI, `Firmware::screen` also tells where the picture lies in memory, and `Firmware::acpi_tables` where the tables that describe the machine begin.

`Bare::exit` ends the emulator. On a physical machine it puts the processor to sleep.

## What runs before your first line

1. QEMU or UEFI puts the program into memory and jumps to its first instruction.
2. The program notes what the firmware knows, and ends the firmware.
3. It gives every value its first value, and turns on 64 bit mode where that is still off.
4. It makes a map of memory, in which each address leads to the place with the same number. Address 0 and the 4,095 bytes behind it are left out, and nothing can write over the code.
5. It turns on the clock and the interrupts.
6. `on start` runs in each reactor.

The build adds all of this. You write no assembly and no linker script. Only the first core of the processor runs.

## Start it from UEFI

```sh
ves run . --uefi
```

The build writes two files. `build/program` is for QEMU, and for [a boot loader](kernel-loader.html) of your own. UEFI starts `build/program.efi`. It prints 101 MiB this way, since UEFI keeps some memory for itself.

A disk that UEFI can start holds that file as `EFI/BOOT/BOOTX64.EFI`, in a FAT volume. The file has no signature, so Secure Boot has to be off.

## On RISC-V

`ves new system QemuVirt64` makes the same project for RISC-V with 64 bits, and `QemuVirt` for 32. The program above and [the console](kernel-console.html) run there without a change. The pages after that need the processor of a PC. The emulator is in the package `qemu-system-riscv` on Debian 13 and Fedora, and in `qemu-system-misc` on Ubuntu 24.04.

## In the editor

1. Choose "New project" on the start page, and the board QemuPC.
2. Press `F5`. The lines of the program appear below, and it takes what you type from the line under them.
3. `F9` sets a breakpoint, as in any other program.
4. "Program arguments" under Debug takes the words that stand behind `ves run .`, such as `--uefi`. A path in them starts at the folder of the project.

[The Ves editor](editor.html) has the rest.
