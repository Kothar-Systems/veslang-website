# Crypto
> Sealed messages, signatures, key exchange, hashes and signed boot, from one source for every target.

The crypto library is written in Ves alone. The types carry most of the rules, so many mistakes with keys don't build.

## Choosing a module

| You need | Take |
|---|---|
| Sealed messages | `ChaCha20Poly1305`. `AsconAEAD128` in little flash. `CCM` or `GCM` when a standard asks for AES. |
| To check who signed firmware that lives 10 years or more | `LMS` or `SLHDSA` |
| Signed messages between devices | `Ed25519`, or `ECDSA` when a partner uses P-256 |
| A key shared with a device you haven't met | `X25519`, or `MLKEM` against a quantum computer |
| Keys from one secret | `HKDF` |
| A link with a standard | `OSCORE`, `MAVLinkSigning`, `SDLSCommands`, `SDLSTelemetry` |
| Only signed images to start | `BootManifest` |
| Files and logs sealed in pieces | `SealedFile` |

## Sealing a message

`Counters` hands out numbers that are never used again, also after a power cut. `make_from_number` makes one into a nonce.

```ves
use Crypto::ChaCha20Poly1305
use Crypto::Counters
use Crypto::Nonces

seal_next(
    key: ChaCha20Poly1305::Key,
    change counter: Counters::Counter,
    change message: secret [u8; ..64],
) = Maybe<ChaCha20Poly1305::Seal> {
    when Counters::take_next(counter, (_) -> true) {
        Some(number) -> {
            nonce = Nonces::make_from_number([0, 0, 0, 1], number)
            Some(ChaCha20Poly1305::seal(key, nonce, "station 1", message))
        }
        Nothing -> Nothing
    }
}
```

`(_) -> true` stands for the function that writes the counter to flash. The text `station 1` is sealed with the message, so nobody can pass it on to station 2.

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
- A secret can't reach a branch, an index or a division.

We tried 71 kinds of misuse, and the build refused all of them.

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
| Codes and keys | `HMAC` `HKDF` `CMAC` `HMACGenerator` |
| Sealed messages | `ChaCha20Poly1305` `CCM` `GCM` `AsconAEAD128` |
| Curves | `X25519` `Ed25519` `ECDH` `ECDSA` |
| Signatures that outlast a quantum computer | `LMS` `HSS` `MLDSA` `SLHDSA`, for checking only |
| Key exchange that outlasts a quantum computer | `MLKEM` |
| Links | `OSCORE` `MAVLinkSigning` `SDLSCommands` `SDLSTelemetry` |
| Firmware | `BootManifest` `SealedFile` |
| Random numbers on a chip | `Random`, and `Noise` for the tests of its source |
| Formats | `CBOR`, for writing only, and `DER` for ECDSA signatures |

## Tests

All 82,713 test cases give the right answer on x86-64, and on 32 and 64 bit Arm and both widths of RISC-V in an emulator. The answers come from published vectors and from models we wrote apart from the library.

Know this before you use it:

- The tests live with the compiler, so you can't run them yet.
- Nobody outside the project has audited it.
- It hasn't run on a physical chip.
