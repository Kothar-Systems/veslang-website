# Files on a disk
> List files, print them, and add lines that are still there after the next start.

`ATADisk::Files` reads and writes a disk with a FAT volume, which every computer can open. It keeps 64 blocks of the disk in memory, so it doesn't fetch the same block twice.

## The files

`src/storage.ves` is new:

```ves project=system/disk file=programs/system/disk/storage.ves title=src/storage.ves
```

`src/commands.ves` gets three commands:

```ves project=system/disk file=programs/system/disk/commands.ves title=src/commands.ves mark=12,13,14,30,31,32
```

`src/main.ves` starts the disk and carries them out:

```ves project=system/disk file=programs/system/disk/main.ves title=src/main.ves mark=1,5,17,18,19,23,28,40,41,42,43,72,76,80,81,82
```

## Make a disk

An image is a file that the emulator takes for a disk. These two commands make one of 64 MB and format it:

```sh
truncate -s 64M disk.img
/sbin/mkfs.fat disk.img
```

Start the system with it. The dot stands for the project in this folder:

```sh
ves run . --disk disk.img
```

```out
the disk is there
ready, type help
note first
kept
note second
kept
files
notes.txt
show notes.txt
first
second
off
```

Start it again, and `show notes.txt` still prints both lines.

## What the disk keeps

A line that `ATADisk::Files::add` wrote may still wait in memory. `ATADisk::Files::save_all` brings it to the disk and answers `true` once the disk has kept it. The system prints `kept` only after that.

`FAT` makes files and no folders, and it doesn't delete or rename. It opens a file in a folder that is there, as in `docs/readme.txt`. [Files on an SD card](cards.html) has the other calls.

## Which disks

`ATADisk` drives a disk at the old ports of a PC, where the emulator puts it. The processor moves each word itself, so it is slow. PCs of today have SATA and NVMe disks, which need a driver that the library doesn't have.

`FAT` and `BlockCache` don't depend on the disk. They tell your program which block to read or write next, so they work with a driver of your own as well.
