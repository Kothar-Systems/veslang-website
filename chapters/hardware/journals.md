# Journals
> A record in flash that survives power loss and can read its older versions.

Settings kept in flash fail in two ways: the power goes during a write, or new firmware reads what old firmware wrote. A journal covers both.

```ves
type Speed: u16 ? 0..4000

type Settings: journal in flash version 2 {
    gain: fraction16 = 0.5
    limit: Speed = 2000

    migrate from 1 {
        limit = clamp(old.limit * 40, Speed)
    }
}
```

Each new record goes behind the last one in flash, with a CRC. It never touches an earlier one, so a write cut short by a power loss leaves the record before it whole.

`migrate from 1` runs at boot when the stored record was written by version 1. `old` is that record. Here version 1 kept the limit in units of 40. `gain` has no line, so it keeps the value it had.

| Line | What it says |
|---|---|
| `limit = old.limit * 40` | The field gets its value from the old record. |
| `fan = 20` | The field `fan` is new. |
| `old limit: u8` | The field had another type then, or it's gone now. |
| `_ = old.fan` | The field `fan` is gone, and its value goes with it. |

A field that is gone needs both of the last two lines. Without them no record of version 1 can be read, and the device starts with its defaults.

## Keep the fields of each version

The program of today can't say which fields an older version had. This command writes them into `journals.txt`, beside `build.ves`:

```sh
ves journals governor
```

Type it when the first device gets a new version, and keep the file with your sources. The command leaves the versions that are in it as they are. A `migrate` block that forgets a field or takes it for another type then stops the build with [V1806](errors.html#V1806). So does a change to a version that a device already has.

Without lines for the old version the build only warns, with [V0229](errors.html#V0229).

## Reading and writing

```ves
reactor Governor {
    owns storage: Region = flash
    var settings: Settings
    input limits: Speed

    on start {
        settings = Settings::recover(storage)
    }

    on input limits(limit) {
        settings.limit = limit
        Settings::commit(settings, storage)
    }
}
```

`Settings::recover` gives the last record that was kept, or the defaults when there is none. `Settings::commit` writes at the line where you call it and nowhere else. The records lie in the last sectors of the region, away from the program. It gives `Kept`, `Full` or `Failed`. When nothing was kept and the program doesn't look at the answer, that's a fault.

## How long the flash lasts

Flash wears out. The Feather's can be erased 10,000 times. Say how often you commit and how many years the flash must last, and the build does the sum:

```ves stop=V0429:5
type Totals: journal in flash version 1 {
    seconds: u32 = 0
} $ {
    period 1s
    lifetime 10
}

reactor Meter {
    owns storage: Region = flash
    var totals: Totals

    on start {
        totals = Totals::recover(storage)
    }

    on every 1s {
        totals.seconds = totals.seconds +| 1
        _ = Totals::commit(totals, storage)
    }
}
```

## The time it takes

On the STM32F405 the program stands still while its flash works: up to 100 µs for a word, up to 500 ms to erase 16 KiB and up to 2 s for 128 KiB. On the Pico 2 it's up to 2 ms for 16 bytes and 240 ms for a sector. A commit never erases. `Journal::prepare` does, so call it at a moment that can wait.

## Tests

We cut the power at each step of a write and an erase, in simulators of the STM32F405 and the Pico 2 and in a model of flash on Linux. Nobody has tried a journal in the flash of a physical chip.

After many power cuts in a row, two starts can give different values, each the last one kept or a newer one. We saw it in 1 of 2,412 histories with a region that can't be erased any more, and in 1 of 69,710 with two versions of a program in turn. A `secret` field stays in the flash as it is until its sector is erased.
