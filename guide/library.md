# Built in names
> The types, functions and modules every program can reach.

## Types with no module

| Type | What it is |
|---|---|
| `Maybe<T>` | `Some(value)` or `Nothing`. |
| `Checked<T>` | `Ok(value)` or `Bad(fault)`. |
| `Waited<T>` | `Done(value)` or `Late`. |
| `Pool<T, n>` | A fixed store of `n` DMA buffers. |
| `Bounded<T, n>` | An array of at most `n` items, with a count. |
| `Region` | A stretch of memory a function may read or write. |
| `Allocator` | The one source of memory sized at run time. |
| `Stack` | A stack carved from a region. |
| `Core`, `Clock`, `IOPorts` | Parts of the processor. |
| `Pin`, `SPI`, `PWM` | Devices. |
| `DMAChannel`, `DMAToken` | A DMA channel, and a transfer in flight. |
| `Transform<a, b>` | A rotation from the frame `a` to the frame `b`. |
| `vector3` | Three `fixed32`, with a unit and a frame if you name them. |

## Functions with no module

| Function | What it does |
|---|---|
| `wrap(x, T)` `clamp(x, T)` `bits(x, T)` | Convert a number. |
| `length(view)` | The count of a view. |
| `map(list, f)` | An array of the results. |
| `each(list, f)` | Runs `f` for its effect. |
| `reduce(list, first, f)` | Carries a total through the list. |
| `keep(list, f)` | The items where `f` holds, in a `Bounded`. |
| `find(list, f)` | The first item where `f` holds, as a `Maybe`. |
| `any` `all` `count` | Test the items. |
| `sum` `min` `max` | Of a list. `min(a, b)` and `max(a, b)` take two values. |
| `zip` `enumerate` | Pair items with another list, or with their index. They stand after `in` or inside another call. |
| `send(port, value)` | Puts a value on an output port. |
| `validate(value)` | Accepts an untrusted value. |
| `declassify(value)` | Lets a secret out. |
| `fields(shape)` | The fields of a record or layout, during the build. |

## Modules

| Module | Members |
|---|---|
| `Log` | `info` `warn` `error` |
| `GPIO` | `high` `low` `toggle` `read` `take_interrupt` |
| `UART` | `start` `send` `send_text` `receive` `listen` `take_byte` |
| `I2C` | `start` `read` `write` `write_read` |
| `USBSerial` | `start` `is_open` `write` `read` on the Pico 2 |
| `ADC` | `start` `read` |
| `Encoder` | `start` `moved` |
| `Button` | `open` `step` |
| `SoftwareWatchdog` | `watch` `report` `end_period` |
| `Atomic` | `add` `read_and_add` `swap` `read` `write` `set_bits` `keep_bits` `turn_bits` |
| `DMA` | `start` `abort` `circular` `is_done` `left` `halt` |
| `Transform` | `from_rows` `from_tested_rows` `from_quaternion` `around_first` `around_second` `around_third` `turn` `join` `inverse` `straightened` |
| `Memory` | `read` `read_at` `read_bytes` `read_array` `view` `write` `fill_after` |
| `Boot` | `entry` `jump` `halt` `startup` |
| `Checksum` | `crc8` `crc16` `crc32` |
| `Crashlog` | `send` |
| `Journal` | `prepare` |
| `BMP280` `LIS3DH` | `start` `read` for a pressure and a motion sensor |
| `CPU` | `on_stack` |
| `Linux` | `write` `write_bytes` `read_input` `read_file` `argument` `time_now` `exit` |
| `Arm`, `X86` | One function for each instruction. |

Some functions belong to a type: `Clock::hertz`, `Pool::get`, `Pool::give`, `Allocator::get`, `Allocator::give`, `Stack::carve`, `SPI::transfer`, and `view`, `size`, `recover` and `commit` on layouts and journals.

## Core libraries

[Alph](alph.html), [Math](math.html) and [Crypto](crypto.html) have chapters of their own.
