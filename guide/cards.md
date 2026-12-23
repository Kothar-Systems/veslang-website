# Files on an SD card
> Write files on a board that every computer can open, and keep them through a power cut.

`SDCard` talks to SD, SDHC and SDXC cards over SPI. `FAT` keeps files on them as FAT16 or FAT32, with long names. Both run without an operating system and without a heap. A card and its volume take about 1,600 bytes of memory.

This program for the Pico 2 adds a line to `log.txt` each time the board starts. First come the bus, and the memory for the card and its volume:

```ves project=card file=programs/card/main.ves lines=1-20 title=src/main.ves
```

Then it wakes the card, finds the volume, and writes:

```ves project=card file=programs/card/main.ves lines=22-48 title=src/main.ves
```

A job on a card that isn't ready ends with `Unready`, so the last answer speaks for all of them. Many cards take 1 MHz from the start, and the SD specification asks for 100 to 400 kHz until a card is awake.

## Jobs

| Call | What it begins |
|---|---|
| `FAT::mount` | Finds the volume, on the whole card or in its first partition. |
| `FAT::open` | Opens a file by its path, to read or to append. |
| `FAT::read` | Puts the next 512 bytes at most into `volume.text`. |
| `FAT::append` | Adds up to 512 bytes at the end of the file. |
| `FAT::save`, `FAT::close` | Put all of it on the card. |
| `FAT::list`, `FAT::read_name` | Go through the names in a folder. |
| `FAT::measure_free` | Counts the free room. |

`SDCard::Files::finish` does a job to its end and says how it went, such as `Finished`, `NotFound` or `NoRoom`. `SDCard::Files::work` moves a number of bytes at most, so a reaction with a deadline calls it once in each period.

## When the power goes

A file keeps every byte from before its last `save` or `close` that finished. Later ones may be missing. A new file is there with its whole name or not at all. A cut may leave room on the card that no file uses, and the repair tool of a computer gives it back.

This holds for a card that keeps the old block or the new one when its power fails. One that spoils the block it's writing can harm the end of a file or a folder.

Each command and each block carries a sum. A job that came to harm on the wires begins again, up to two times, and every wait has a limit.

## What it can't do

- It makes files and no folders, and it doesn't delete or rename.
- It adds at the end and reads from the start. It doesn't write in the middle.
- It doesn't read exFAT, which cards of 64 GB and more come with. Format them as FAT32.
- One file is open at a time.

A simulated Pico 2 has written such files, and a computer read them back. Nobody has tried it with a card yet.
