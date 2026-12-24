# A boot loader
> What a boot loader has to do, and the functions of the library for each step.

UEFI starts a small program, the loader. The loader brings your system from the disk into memory and jumps to it. The system is then a file on the disk, which you can replace without touching the loader.

This page has the parts, and you put them together. A whole loader is about 60 lines long.

## What UEFI starts

A loader is a project of its own:

```sh
ves new loader QemuPC
ves build loader
```

The build writes `loader/build/program.efi`. UEFI looks for the file `EFI/BOOT/BOOTX64.EFI` in a FAT volume on the disk, so that's where it has to lie on a machine. `ves run loader --uefi` does this for the emulator.

## Room for both

The loader and the system are in memory at the same time, so each needs a place of its own. A system from `ves new` lies at 32 MiB, from `0x0200_0000` to `0x0340_0000`. Give the loader a place behind that, and name the room of the system as a third region in the `build.ves` of the loader:

```ves shown title=build.ves
flash: Region = Region { start = 0x0400_0000, size = 4MiB }
sram: Region = Region { start = 0x0440_0000, size = 16MiB }
system_room: Region = Region { start = 0x0200_0000, size = 20MiB }
```

All three belong into `regions = [flash, sram, system_room]`. A reactor owns the room with `owns room: Region = system_room`, and no other one can write there.

UEFI keeps some memory for itself, and that differs from one machine to the next. So ask before you write:

```ves shown
_ = Firmware::is_free(room.start, room.size) or stop(NoRoom)
```

`stop` and `NoRoom` are your own. Name each thing that can go wrong in a choice, and give each one a line in the log:

```ves shown
type Trouble: choice -> u8 {
    NoRoom
    NoDisk
    NoFile
    NoSystem
}

stop(trouble: Trouble) = never {
    when trouble {
        NoRoom -> Log::error("the memory for the system is taken")
        NoDisk -> Log::error("the first disk has no volume")
        NoFile -> Log::error("the disk has no file named system")
        NoSystem -> Log::error("the file is no program for this room")
    }

    Bare::exit(1)
}
```

The type `never` says that `stop` doesn't come back.

`Log` prints the text that stands in the call, and numbers and truth values in braces. It takes no name of a text, so `Log::error("{why}")` doesn't build. That's why each row has a text of its own. A text that comes from a file goes out byte by byte, with a reactor that `owns port: SerialPort = serial0`:

```ves shown
print(change port: SerialPort, text: [u8; ..512]) = none {
    for byte in text {
        _ = Serial::send(port, byte) or ret
    }
}
```

## Read the file

`ATADisk::Files` reads the disk, as on the page [Files on a disk](kernel-disk.html). `read_all` puts a whole file into a list with a limit. A system of these pages is smaller than 1 MiB:

```ves shown
var file_memory: Bounded<u8, 1_048_576> $ {
    zeroed
}
```

```ves shown
found = ATADisk::Files::start(ports, storage, ATADisk::first_channel, false)
read = ATADisk::Files::read_all(ports, storage, "system", file)
```

Both answer `Finished` when all went well, so `_ = read == Finished or stop(NoFile)` ends the loader when the file isn't there.

## Put it in its place

`ves build system` writes `build/program`, a file in the ELF format. It says which part goes to which address. `ELF::copy_into` checks the file, copies each part, and gives the address where the program begins:

```ves shown
place(change room: Region, file: [u8; ..1_048_576]) = addr {
    when ELF::copy_into(room, file) {
        Some(address) -> address
        Nothing -> stop(NoSystem)
    }
}
```

It gives `Nothing` when the file is cut off, is no program without a system, or has a part outside the room.

## Jump

`Boot::entry` looks at that address and gives a value of the type `Entry`, or `Nothing` when no Ves program begins there. Nothing else makes such a value, and `Boot::jump` takes only that. So a jump to a wrong number doesn't build.

```ves shown
leave(change core: Core, room: Region, address: addr) = never {
    when Boot::entry(room, address) {
        Some(entry) -> Boot::jump(core, entry)
        Nothing -> stop(NoSystem)
    }
}
```

`core` is `owns core: Core = main_core`. The jump turns the interrupts off, clears every [secret](outside-data.html) in memory and starts the system. It hands on what the firmware told, so `Firmware::range` works in the system as well.

## The steps in order

1. Ask whether the room is free.
2. Start the disk and read the file.
3. Copy its parts into the room.
4. Test the address, and jump.

All of it fits into `on start` of one reactor.

## Start it

`ves run` takes a folder for the disk. Put the system in it, beside the programs of [the page before](kernel-programs.html):

```sh
ves build system
cp system/build/program disk/system
ves run loader --uefi --disk disk
```

The system says `ready, type help`, as it does without a loader.

In the editor, open the project `loader` and put `--uefi --disk ../disk` into "Program arguments" under Debug. `F5` starts it then. The system gets into the folder `disk` [through the terminal](kernel-programs.html#from-the-editor).

A disk of a machine holds both. It needs a FAT volume with the loader as `EFI/BOOT/BOOTX64.EFI`, and the file `system` beside the folder `EFI`.

None of these functions checks who made the file. The loader starts any Ves program that fits.

## When it doesn't start

- The UEFI shell appears. The firmware couldn't place the loader, because it uses that memory itself. In the emulator, 16 MiB is such a place and 64 MiB is free.
- `Firmware::is_free` gives `false`. Move `flash` and `sram` of the system to another place, and `system_room` with them.
- `ELF::copy_into` gives `Nothing`. The regions in the `build.ves` of the system have to lie inside `system_room`.
- `read_all` answers `NotFound`. Names on the disk are those in the folder, and the file has to lie at the top.
