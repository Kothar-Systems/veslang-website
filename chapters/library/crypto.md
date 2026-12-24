# Crypto
> Sealed messages, signatures, key exchange, encrypted drives and signed boot, from one source for every target.

The crypto library is written in Ves alone. The types carry most of the rules, so many mistakes with keys don't build.

## Choosing a module

| You need | Take |
|---|---|
| Sealed messages | `ChaCha20Poly1305`. `AsconAEAD128` in little flash. `CCM` or `GCM` when a standard asks for AES. |
| To check who signed firmware that lives 10 years or more | `LMS` or `SLHDSA` |
| Signed messages between devices | `Ed25519`, or `ECDSA` when a partner uses P-256 |
| A key shared with a device you haven't met | `X25519`, or `MLKEM` against a quantum computer |
| Keys from one secret | `HKDF` |
| A link with a standard | `OSCORE`, `MAVLinkSigning`, `SDLSCommands`, `SDLSTelemetry`, or `MACsec` for Ethernet frames |
| Only signed images to start | `BootManifest` |
| To prove which firmware runs | `DICE` |
| Files and logs sealed in pieces | `SealedFile` |
| Encrypted sectors of a drive | `XTS`, and `KeyWrap` for its key |

## Sealing a message

`Counters` hands out numbers that are never used again, also after a power cut, as long as your function keeps the limit it is given. Here a [journal](journals.html) keeps it. `make_from_number` makes a number into a nonce.

```ves
use Crypto::ChaCha20Poly1305
use Crypto::Counters
use Crypto::Nonces

type Reached: journal in flash version 1 {
    limit: u64 = 0
}

keep_limit(change storage: Region, limit: u64) = bool {
    when Reached::commit(Reached { limit = limit }, storage) {
        Kept -> true
        _ -> false
    }
}

seal_next(
    key: ChaCha20Poly1305::Key,
    change counter: Counters::Counter,
    change storage: Region,
    change message: secret [u8; ..64],
) = Maybe<ChaCha20Poly1305::Seal> {
    when Counters::take_next(counter, (limit) -> keep_limit(storage, limit)) {
        Some(number) -> {
            nonce = Nonces::make_from_number([0, 0, 0, 1], number)
            Some(ChaCha20Poly1305::seal(key, nonce, "station 1", message))
        }
        Nothing -> Nothing
    }
}
```

After a reset, `Counters::resume` goes on from the limit in the journal. When nothing could be kept, `take_next` gives `Nothing`, and no message goes out. The text `station 1` is sealed with the message, so nobody can pass it on to station 2.

## Encrypted drives

`XTS` encrypts the sectors of a drive in place, so a sector stays as long as it was. Its key lies in flash, wrapped under a key of the device:

```ves
use Crypto::KeyWrap
use Crypto::XTS

unlock(device_key: KeyWrap::Key<32>, wrapped_key: [u8; 72]) = Maybe<XTS::Key<32>> {
    when KeyWrap::unwrap_secret(device_key, wrapped_key) {
        Some(media_key) -> XTS::make_key(media_key.items[0..31], media_key.items[32..63])
        Nothing -> Nothing
    }
}

read_sector(key: XTS::Key<32>, number: u64, change sector: secret [u8; 512]) = none {
    XTS::decrypt(key, number, sector)
}
```

Erase every copy of the 72 wrapped bytes, and the whole drive is lost at once. A sector has no room for a tag, so `XTS` can't tell that somebody changed one. Sign or seal what must not change, such as firmware.

## What each kind of firmware takes

These are whole programs for boards with no operating system. The stack is the most that each one can use, and both columns come from `ves report`.

| Firmware | Modules | Flash | Stack |
|---|---|---|---|
| An oven that takes sealed commands from a phone | `AsconAEAD128` `Counters` `Replay` | 4,296 bytes | 814 bytes |
| A loader with two slots that starts only signed images | `BootManifest` | 23,336 bytes | 3,054 bytes |
| A boot stage that gives the kernel an identity | `DICE` | 22,152 bytes | 4,814 bytes |
| A network card that seals each frame | `MACsec` | 11,096 bytes | 2,174 bytes |
| A drive that encrypts its sectors | `XTS` `KeyWrap` | 13,120 bytes | 3,133 bytes |
| Two devices that pair | `X25519` `HKDF` | 11,608 bytes | 1,583 bytes |
| A Pico 2 that seals its readings and keeps count in flash | `ChaCha20Poly1305` `Counters` | 17,688 bytes | 1,580 bytes |

The oven checks a command in at most 25,615 cycles of a Cortex-M4. Its code says `cycles 30_000`, and a change that takes longer stops the build.

## What the build refuses

Two messages under one nonce break the seal of both. `seal` takes the nonce, so its name is gone after one use:

```ves stop=V0521:13
use Crypto::ChaCha20Poly1305
use Crypto::Counters
use Crypto::Nonces

seal_both(
    key: ChaCha20Poly1305::Key,
    take number: Counters::Number,
    change first: secret [u8; ..64],
    change second: secret [u8; ..64],
) = none {
    nonce = Nonces::make_from_number([0, 0, 0, 1], number)
    _ = ChaCha20Poly1305::seal(key, nonce, "station 1", first)
    _ = ChaCha20Poly1305::seal(key, nonce, "station 1", second)
}
```

A key belongs to one algorithm:

```ves stop=V0510:10
use Crypto::ChaCha20Poly1305
use Crypto::Ed25519
use Crypto::Nonces

seal_wrong(
    key: Ed25519::SigningKey,
    take nonce: Nonces::Nonce<12>,
    change message: secret [u8; ..64],
) = none {
    _ = ChaCha20Poly1305::seal(key, nonce, "station 1", message)
}
```

- A key is erased where its owner's path ends, on every path.
- `open` changes nothing when the tag is wrong.
- A secret can't reach a branch, an index or a division. So the library works out AES with no table, and its time doesn't depend on the key. [Outside data and secrets](outside-data.html#secrets) says what that rests on.

We tried 82 kinds of misuse, and the build refused all of them. Attacks through power use, radio noise or a disturbed chip are outside what it checks.

## All modules

A program names the module it uses, with `Crypto::` in front:

```ves
use Crypto::SHA256

check SHA256::hash([0x61, 0x62, 0x63])[0] == 0xBA
```

| Part | Modules |
|---|---|
| Hashes | `SHA256` `SHA384` `SHA512` `SHA3` `AsconHash256` |
| Hashes of any length | `SHAKE128` `SHAKE256` `CSHAKE128` `AsconXOF128` `AsconCXOF128` |
| Codes and keys | `HMAC` `HKDF` `CMAC` `KeyWrap` `HMACGenerator` |
| Sealed messages | `ChaCha20Poly1305` `CCM` `GCM` `AsconAEAD128` |
| Curves | `X25519` `Ed25519` `ECDH` `ECDSA` |
| Signatures that outlast a quantum computer | `LMS` `HSS` `MLDSA` `SLHDSA`, for checking only |
| Key exchange that outlasts a quantum computer | `MLKEM` |
| Links | `OSCORE` `MACsec` `MAVLinkSigning` `SDLSCommands` `SDLSTelemetry` |
| Drives | `XTS` |
| Firmware | `BootManifest` `DICE` `SealedFile` |
| Random numbers on a chip | `Random`, and `Noise` for the tests of its source |
| Formats | `CBOR`, for writing only, and `DER` for ECDSA signatures |

## Tests

All 84,467 test cases give the right answer on x86-64, on 32 and 64 bit Arm and on both widths of RISC-V. The answers come from published vectors and from models we wrote apart from the library.

Know this before you use it:

- The tests live with the compiler, so you can't run them yet.
- It has not been professionally audited, and it may hold mistakes that its tests do not find. Have it reviewed before you rely on it for safety, money or secrets.
- It hasn't run on a physical chip.
