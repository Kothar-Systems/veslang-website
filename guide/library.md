# Library
> The types, functions and modules every program can reach.

## Types with no module

| Type | What it is |
|---|---|
| `Maybe<T>` | `Some(value)` or `Nothing`. |
| `Checked<T>` | `Ok(value)` or `Bad(fault)`. |
| `Waited<T>` | `Done(value)` or `Late`. |
| `Pool<T, n>` | A fixed store of `n` items. |
| `Bounded<T, n>` | An array of at most `n` items, with a count. |
| `Region` | A stretch of memory a function may read or write. |
| `Allocator` | The one source of memory sized at run time. |
| `Stack` | A stack carved from a region. |
| `Core`, `Clock`, `IOPorts` | Parts of the processor. |
| `Pin`, `SPI`, `PWM`, `DRAMController` | Devices. |
| `DMAChannel`, `DMAToken` | A DMA channel, and a transfer in flight. |
| `Transform<a, b>`, `vector3` | A change of frame, and a vector in one. |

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
| `sum` `min` `max` | Of a list. For two values, write `min([a, b])`. |
| `zip` `enumerate` | Pair items with another list, or with their index. |
| `send(port, value)` | Puts a value on an output port. |
| `validate(value)` | Accepts an untrusted value. |
| `declassify(value)` | Lets a secret out. |
| `transform(attitude, vector)` | Moves a vector to another frame. |
| `fields(shape)` | The fields of a record or layout, during the build. |

## Modules

| Module | Members |
|---|---|
| `Log` | `info` `warn` |
| `GPIO` | `high` `low` |
| `Atomic` | `add` `swap` |
| `DMA` | `start` `abort` `circular` |
| `Memory` | `read` `read_at` `read_bytes` `read_array` `view` `write` `fill_after` |
| `Boot` | `entry` `jump` `halt` `startup` |
| `Crashlog` | `send` |
| `CPU` | `on_stack` |
| `MMU` | `map` |
| `DRAM` | `calibrate` |
| `Linux` | `write` `exit` |
| `Arm`, `X86` | One function for each instruction. |

Some functions belong to a type: `Clock::hertz`, `Pool::get`, `Pool::give`, `Allocator::get`, `Allocator::give`, `Stack::carve`, `SPI::transfer`, and `view`, `size`, `recover` and `commit` on layouts and journals.

## Cryptography

`library/crypto` is written in Ves alone and runs on every target from one source.

| Part | Modules |
|---|---|
| Hashes | `SHA256` `SHA384` `SHA512` `SHA3` `SHAKE128` `SHAKE256` `AsconHash256` |
| Codes and keys | `HMAC` `HKDF` `CMAC` `Poly1305` |
| Sealed messages | `ChaCha20Poly1305` `CCM` `GCM` `AsconAEAD128` |
| Curves | `X25519` `Ed25519` `ECDH` `ECDSA` |
| Signatures that outlast a quantum computer | `LMS` `HSS` `MLDSA`, for checking only |
| Key exchange that outlasts one | `MLKEM` |
| Links | `Noise` `OSCORE` `MAVLinkSigning` `SDLSCommands` `SDLSTelemetry` |
| Firmware | `BootManifest` `SealedFile` |

288,968 of 288,968 answers match published test vectors and independent models, on x86-64, Cortex-M code and both widths of RISC-V, in an emulator. A nonce can be used once, a key has one owner, and the build refused all 54 kinds of misuse we tried.

Know this before you use it:

- Nobody outside the project has audited it.
- It hasn't run on a physical chip.
- On Cortex-M and RISC-V the compiler can still leave a copy of a key in memory.
