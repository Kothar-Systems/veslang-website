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

The record lives in two slots, each with a sequence number and a CRC. A write cut short by a power loss leaves the other slot valid.

`migrate from 1` runs at boot when the stored record was written by version 1. `old` is that record. Here version 1 kept the limit in units of 40.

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

`Settings::recover` gives the newest valid slot, or the defaults when neither is valid. `Settings::commit` writes at the line where you call it and nowhere else.

## Tests

We cut the power at each step of a write and an erase, in simulators of the STM32F405 and the Pico 2 and in a model of flash on Linux. Nobody has tried a journal in the flash of a physical chip.

After many power cuts in a row, two starts can give different values, each the last one kept or a newer one. We saw it in 1 of 2,412 histories with a region that can't be erased any more, and in 1 of 69,710 with two versions of a program in turn. A `secret` field stays in the flash as it is until its sector is erased.
