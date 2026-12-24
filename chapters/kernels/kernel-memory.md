# Memory and pages
> Keep a list of the free memory, and say what each part of it may do.

A processor for a PC cuts memory into frames of 4 KiB. A map says which address leads to which frame, and whether code there may run and values there may change. The start already made one map. This page makes one of your own, because later each program gets a map too.

## The files

`src/system_memory.ves` is new:

```ves project=system/memory file=programs/system/memory/system_memory.ves title=src/system_memory.ves
```

`src/main.ves` uses it. The marked lines are new:

```ves project=system/memory file=programs/system/memory/main.ves title=src/main.ves mark=2,3,4,7,8,9,11,12,13,16,19,20,25,27,28,29,30,63,72,73,74
```

`build.ves` and `src/commands.ves` stay as they are.

```out
ready, type help
memory
27518 frames of 4 KiB are free
```

## Free frames

`Frames` has one bit for each frame. `Frames::give` marks memory as free, and `Frames::reserve_all` keeps some of it from being taken. `Frames::take_row` takes frames that lie side by side, and gives `Nothing` when there is no such row.

`Frames<512>` has 512 words of 64 bits, so it covers 32,768 frames, which are 128 MiB. Write `Frames<2048>` for 512 MiB.

## The map

`Pages::map_range` puts a stretch of memory into the map. Each stretch has a use:

| Use | What code may do there |
|---|---|
| `Code` | Run and read. |
| `Data` | Read and write. |
| `Constants` | Read. |

No use allows both writing and running. So a mistake that writes past a list can't change the program, and what it wrote can't run.

`Uncached` is for the registers of devices, which the processor has to read afresh each time. On a PC they lie below 4 GiB.

`Pages::map_range` answers `Finished`, `NoRoom` when the tables are full, `Taken` when an address already leads somewhere, or `Misplaced` when an address is no multiple of 4 KiB. After any answer but `Finished` the map is as it was before.

`Pages::use_now` gives the map to the processor. It has to hold the code that runs, its values and the devices it uses, or the next instruction is a fault.

The tables lie outside the reactor, so they last through a restart. That's why `map_all` first looks whether the map is already there.
