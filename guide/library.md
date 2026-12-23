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
| `zip` `enumerate` | Pair items with another list, or with their index. |
| `send(port, value)` | Puts a value on an output port. |
| `validate(value)` | Accepts an untrusted value. |
| `declassify(value)` | Lets a secret out. |
| `fields(shape)` | The fields of a record or layout, during the build. |

## Modules

| Module | Members |
|---|---|
| `Log` | `info` `warn` `error` |
| `GPIO` | `high` `low` `toggle` `read` |
| `ADC` | `start` `read` |
| `Encoder` | `start` `moved` |
| `Button` | `open` `step` |
| `SoftwareWatchdog` | `watch` `report` `end_period` |
| `Atomic` | `add` `swap` |
| `DMA` | `start` `abort` `circular` |
| `Transform` | `from_rows` `from_tested_rows` `from_quaternion` `around_first` `around_second` `around_third` `turn` `join` `inverse` `straightened` |
| `Memory` | `read` `read_at` `read_bytes` `read_array` `view` `write` `fill_after` |
| `Boot` | `entry` `jump` `halt` `startup` |
| `CPU` | `on_stack` |
| `Linux` | `write` `exit` |
| `Arm`, `X86` | One function for each instruction. |

Some functions belong to a type: `Clock::hertz`, `Pool::get`, `Pool::give`, `Allocator::get`, `Allocator::give`, `Stack::carve`, `SPI::transfer`, and `view`, `size`, `recover` and `commit` on layouts and journals.

## Math

`Math::Float32` has 24 functions of one `f32`, from `sine` and `logarithm` to `square_root` and `arc_tangent`. Each gives the `f32` closest to the true answer, with the same bits on every processor. [The math library](../math.html) has the test results and the speed beside C.

```ves
use Math::Float32

check Float32::square_root(16.0) == 4.0

height(angle: f32) = f32 -> Float32::sine(angle)
```

`angle_of` gives the angle of a vector in all four quarters, like `atan2f` in C. A boat that stands still has no course, so the build makes you write that row:

```ves
use Math::Float32

course(north: f32, east: f32, last: f32) = f32 {
    when Float32::angle_of(east, north) {
        Some(angle) -> angle
        Nothing -> last
    }
}
```

A function says which inputs it takes, as `exponential(x)` does with `x <= 88.72283`, and the build proves it at each call. `Math::Float64` has e to the power x, 2 to the power x and 10 to the power x so far. `Math::Whole`, `Math::Fixed32`, `Math::Fraction16`, `Math::Fraction32` and `Math::Turn` work on whole numbers and fixed point.

## Numbers and text

`Text::NumberText` turns numbers into text and text into numbers, with no heap.

```ves
use Text::NumberText

gain_of(line: [u8; ..32]) = fixed32 {
    when NumberText::to_fixed32(line) {
        Some(gain) -> gain
        Nothing -> 1.0
    }
}
```

| Function | What it does |
|---|---|
| `from_f32` `from_f64` `from_fixed32` `from_fraction16` `from_fraction32` | The shortest decimal that reads back as the same number. |
| `from_u64` `from_i64` | A whole number in base 10. |
| `hexadecimal(value, least)` `binary(value, least)` | Base 16 or 2, with zeros in front up to `least` digits. |
| `to_f32` `to_f64` `to_fixed32` `to_fraction16` `to_fraction32` | The number nearest to a decimal such as `-12`, `.5` or `2.5e-7`. |
| `to_u64` `to_i64` `to_hexadecimal` `to_binary` | A whole number from its digits. |

A text that is no number gives `Nothing`, and so does a number outside the type. [The tests and the speed](../math.html#text) are beside those of C, C++ and Rust.

## Cryptography

`library/crypto` is written in Ves alone and runs on every target from one source. A program names the module it uses, with `Crypto::` in front:

```ves
use Crypto::SHA256

check SHA256::hash([0x61, 0x62, 0x63])[0] == 0xBA
```

| Part | Modules |
|---|---|
| Hashes | `SHA256` `SHA384` `SHA512` `SHA3` `AsconHash256` |
| Hashes of any length | `SHAKE128` `SHAKE256` `CSHAKE128` `AsconXOF128` `AsconCXOF128` |
| Codes and keys | `HMAC` `HKDF` `CMAC` `HMACGenerator` |
| Sealed messages | `ChaCha20Poly1305` `CCM` `GCM` `AsconAEAD128` |
| Curves | `X25519` `Ed25519` `ECDH` `ECDSA` |
| Signatures that outlast a quantum computer | `LMS` `HSS` `MLDSA` `SLHDSA`, for checking only |
| Key exchange that outlasts a quantum computer | `MLKEM` |
| Links | `Noise` `OSCORE` `MAVLinkSigning` `SDLSCommands` `SDLSTelemetry` |
| Firmware | `BootManifest` `SealedFile` |
| Formats | `CBOR`, for writing only, and `DER` for ECDSA signatures |

All 82,713 test cases give the right answer on x86-64, and on 32 and 64 bit Arm and both widths of RISC-V in an emulator. The answers come from published vectors and from models we wrote apart from the library. A nonce can be used once, a key has one owner, and the build refused all 71 kinds of misuse we tried.

When a function that touches a secret returns to one that doesn't, the build clears the registers and the stack it used.

Know this before you use it:

- The tests live with the compiler, so you can't run them yet.
- Nobody outside the project has audited it.
- It hasn't run on a physical chip.
