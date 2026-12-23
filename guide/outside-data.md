# Outside data and secrets
> Packets, bytes that can't be trusted yet, and keys that must not leak through timing.

## What goes wrong in C

C lets whoever sent the message decide how much of your memory goes back.

```case server
```

## Packets

A layout describes bytes on a wire as well as registers. A field names its byte order.

```ves
type Packet: layout {
    kind: u8 at byte 0
    speed: u16 big at byte 1
    sequence: u8 at byte 3
    crc: u8 at byte 4 checksum crc8
}

parse(bytes: [u8; ..8]) = Maybe<Packet> {
    when Packet::view(bytes) {
        Ok(packet) -> Some(packet)
        Bad(_) -> Nothing
    }
}

check Packet::size == 5
```

`Packet::view` checks the length, every field and the checksum, copies the bytes and gives `Ok` or `Bad`. After `Ok`, the packet is an ordinary value. A checksum finds bytes that went wrong on the way. It doesn't say who sent them, and [Crypto](crypto.html) does.

A field may count an array that follows it, and say how it counts. This frame comes from the radio receiver of a drone. Its `size` is two more than the bytes of the payload, the check begins at `kind`, and the check byte lies right behind the last byte that is there:

```ves
type Frame: layout {
    address: u8
    size: u8 length payload + 2
    kind: u8
    payload: [u8; ..60]
    crc: u8 checksum crc8 from kind
}
```

`pack` goes the other way and gives the bytes to send. You name every field but the count and the checksum, and `pack` fills those in:

```ves
make_packet(speed: u16, sequence: u8) = [u8; 5] {
    Packet::pack(Packet { kind = 1, speed = speed, sequence = sequence })
}

make_frame(kind: u8, payload: [u8; ..60]) = Bounded<u8, Frame::size> {
    Frame::pack(Frame { address = 0xC8, kind = kind, payload = payload })
}
```

## Untrusted values

Bytes from a register, a wire, raw memory or C are `untrusted`. Until something checks them they can't be an index, a size or the subject of a branch.

```ves stop=V1101:5
type Slot: usize ? 0..3

table: [u8; 4] = [1, 2, 3, 4]

lookup(slot: untrusted Slot) = u8 -> table[slot]
```

Two things turn an untrusted value into a plain one. A layout's `view` checks a whole message. `validate` accepts a single value as it is, and the report lists every place that calls it.

```ves
classify(byte: untrusted u8) = u8 {
    when validate(byte) {
        0 -> 0
        _ -> 1
    }
}
```

## Secrets

A compare that stops at the first wrong letter tells whoever is timing it how much they got right.

```case key
```

A `secret` value never decides a branch, an index or an early exit, because each of those can be measured from outside.

```ves stop=V1102:2
check_key(key: secret u8) = u8 {
    when key {
        0 -> 0
        _ -> 1
    }
}
```

Comparing two tags byte by byte and stopping at the first difference tells an attacker where the difference is. This version always reads all 16 bytes:

```ves
tags_match(expected: secret [u8; 16], given: [u8; 16]) = secret bool {
    difference = reduce(zip(expected, given), 0, (total, (wanted, got)) -> total | (wanted ^ got))

    difference == 0
}

accept(expected: secret [u8; 16], given: [u8; 16]) = bool {
    declassify(tags_match(expected, given))
} $ {
    public
}
```

`declassify` is the one way out of `secret`, and the report lists each use. The check runs on the final machine code, against the instructions of each core whose time does not depend on their data. On x86-64 equal times also need a mode that only the kernel can turn on, and on RISC-V a core with Zkt. The build checks neither. We took the times from the makers' documents and haven't measured them.
